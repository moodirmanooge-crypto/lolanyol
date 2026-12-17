// ════════════════════════════════════════════════════════════
//  LOLNYOL — Push notifications (codebase: "lolnyol")
//  Kaliya collections-ka lolnyol_ ayay taabanayaan.
//   • lolnyolOrderCreated   → merchant-ka dukaanka + admin-ka
//   • lolnyolOrderStatus    → customer-ka (approved / shipped / delivered / cancelled)
//   • lolnyolPayoutRequest  → admin-ka (withdraw request)
//   • lolnyolPayoutStatus   → merchant-ka (lacagta waa la bixiyay / diiday)
// ════════════════════════════════════════════════════════════
const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { logger } = require("firebase-functions");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();
const db = getFirestore();
const REGION = "us-central1";
const USERS = "lolnyol_users";

const money = (n) => "$" + Number(n || 0).toFixed(2);

/** Token-yada users-ka query-ga ku jira */
async function tokensOf(query) {
  const snap = await query.get();
  const list = [];
  snap.forEach((d) => {
    const t = d.get("fcmTokens");
    if (Array.isArray(t)) t.forEach((tok) => tok && list.push({ tok, ref: d.ref }));
  });
  return list;
}

/** Dir + nadiifi token-yada dhintay */
async function send(entries, title, body, data) {
  const uniq = [];
  const seen = new Set();
  for (const e of entries) if (!seen.has(e.tok)) { seen.add(e.tok); uniq.push(e); }
  if (!uniq.length) return;
  const strData = {};
  Object.entries(data || {}).forEach(([k, v]) => (strData[k] = String(v ?? "")));

  for (let i = 0; i < uniq.length; i += 500) {
    const chunk = uniq.slice(i, i + 500);
    const res = await getMessaging().sendEachForMulticast({
      tokens: chunk.map((e) => e.tok),
      notification: { title, body },
      data: strData,
      android: {
        priority: "high",
        notification: {
          channelId: "lolnyol_orders",
          sound: "default",
          color: "#800020",
          defaultVibrateTimings: true,
        },
      },
      apns: { payload: { aps: { sound: "default", badge: 1 } } },
    });
    const dead = [];
    res.responses.forEach((r, idx) => {
      const code = r.error && r.error.code;
      if (code === "messaging/registration-token-not-registered" || code === "messaging/invalid-registration-token") {
        dead.push(chunk[idx]);
      }
    });
    await Promise.all(
      dead.map((e) => e.ref.update({ fcmTokens: FieldValue.arrayRemove(e.tok) }).catch(() => null))
    );
    logger.info(`push "${title}" → ok ${res.successCount}, fail ${res.failureCount}`);
  }
}

const admins = () => tokensOf(db.collection(USERS).where("role", "==", "admin"));
const merchantUsers = (mid) => tokensOf(db.collection(USERS).where("merchantId", "==", mid));
const customer = (uid) => tokensOf(db.collection(USERS).where("uid", "==", uid));

// 🛒 Dalab cusub
exports.lolnyolOrderCreated = onDocumentCreated(
  { document: "lolnyol_orders/{orderId}", region: REGION },
  async (event) => {
    const o = event.data && event.data.data();
    if (!o) return;
    const orderId = event.params.orderId;
    const code = o.orderCode || orderId.slice(0, 8).toUpperCase();
    const items = Array.isArray(o.items) ? o.items.length : o.itemCount || 1;
    const data = { type: "order", orderId, merchantId: o.merchantId || "" };

    const [m, a] = await Promise.all([merchantUsers(o.merchantId || "-"), admins()]);
    await send(
      m,
      `🛒 New Order #${code}`,
      `${o.customerName || "Customer"} • ${items} item(s) • ${money(o.total)} — taabo si aad u aragto`,
      data
    );
    await send(
      a,
      `🛒 New order — ${o.merchantName || o.merchantId}`,
      `#${code} • ${o.customerName || "Customer"} • ${money(o.total)}`,
      data
    );
  }
);

// 📦 Xaaladda dalabka → customer-ka
exports.lolnyolOrderStatus = onDocumentUpdated(
  { document: "lolnyol_orders/{orderId}", region: REGION },
  async (event) => {
    const before = event.data.before.data() || {};
    const after = event.data.after.data() || {};
    if (before.status === after.status || !after.customerId) return;
    const code = after.orderCode || event.params.orderId.slice(0, 8).toUpperCase();
    const store = after.merchantName || "Store";
    const msg = {
      approved: [`✅ Order #${code} approved`, `${store} ayaa aqbalay dalabkaaga`],
      shipped: [`🚚 Order #${code} is on the way`, "Dalabkaagu waa soo socdaa"],
      delivered: [`🎉 Order #${code} delivered`, "Dalabkaaga waa la gaarsiiyay — mahadsanid!"],
      cancelled: [`❌ Order #${code} cancelled`, "Dalabkaaga waa la joojiyay"],
    }[after.status];
    if (!msg) return;
    const data = { type: "order_status", orderId: event.params.orderId, status: after.status };
    await send(await customer(after.customerId), msg[0], msg[1], data);

    // customer-ku wuu joojiyay → merchant-ka ogeysii
    if (after.status === "cancelled" && after.cancelledBy === "customer") {
      await send(
        await merchantUsers(after.merchantId || "-"),
        `❌ Order #${code} cancelled`,
        `${after.customerName || "Customer"} ayaa joojiyay dalabka`,
        { type: "order", orderId: event.params.orderId }
      );
    }
  }
);

// 💰 Codsi lacag-bixin → admin
exports.lolnyolPayoutRequest = onDocumentCreated(
  { document: "lolnyol_withdraw_requests/{id}", region: REGION },
  async (event) => {
    const w = event.data && event.data.data();
    if (!w) return;
    await send(
      await admins(),
      "💰 Payout request",
      `${w.merchantName || w.merchantId} • ${money(w.amount)} → ${w.method || ""} ${w.phone || ""}`,
      { type: "payout", requestId: event.params.id, merchantId: w.merchantId || "" }
    );
  }
);

// 💰 Payout la bixiyay / diiday → merchant
exports.lolnyolPayoutStatus = onDocumentUpdated(
  { document: "lolnyol_withdraw_requests/{id}", region: REGION },
  async (event) => {
    const b = event.data.before.data() || {};
    const a = event.data.after.data() || {};
    if (b.status === a.status) return;
    const title = a.status === "completed" ? "💰 Lacagtaada waa la bixiyay" : a.status === "rejected" ? "Payout rejected" : null;
    if (!title) return;
    await send(
      await merchantUsers(a.merchantId || "-"),
      title,
      `${money(a.amount)} → ${a.phone || ""}${a.reason ? " • " + a.reason : ""}`,
      { type: "payout", requestId: event.params.id }
    );
  }
);
