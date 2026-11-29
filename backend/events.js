import wixData from 'wix-data';

/**
 * Wix Backend Events Handler (backend/events.js)
 *
 * Automatically triggered by Wix whenever:
 * 1. A member purchases a Paid Plan (Pricing Plan)
 * 2. An order or payment status changes
 * 
 * Automatically provisions access in the "ProgramEnrollments" collection
 * so the mobile app and website unlock immediately without manual intervention.
 */

const DB_OPTIONS = { suppressAuth: true };

/**
 * Triggered when a member purchases or activates a pricing plan
 */
export async function wixPaidPlans_onPlanPurchased(event) {
  try {
    const order = event.order || {};
    const memberId = order.memberId || (order.buyer && order.buyer.memberId) || "";
    const email = (order.buyer && order.buyer.email) || order.email || "";
    const planName = order.planName || order.name || "Academic Membership";
    const planId = order.planId || "";
    const price = order.price ? order.price.toString() : "0";

    // 1. Record or update PaidPlans/Orders
    const orderRecord = {
      orderId: order._id || ("ord_" + Date.now()),
      planId: planId,
      planName: planName,
      memberId: memberId,
      buyer: {
        memberId: memberId,
        email: email
      },
      email: email,
      price: price,
      status: "ACTIVE",
      validUntilCanceled: true,
      startDate: new Date(),
      createdDate: new Date()
    };

    await wixData.insert("PaidPlans/Orders", orderRecord, DB_OPTIONS).catch(() => null);

    // 2. Provision or update Academic Plan access in ProgramEnrollments
    if (memberId || email) {
      let query = wixData.query("ProgramEnrollments");
      if (email && memberId) {
        query = query.eq("email", email.toLowerCase().trim()).or(wixData.query("ProgramEnrollments").eq("memberId", memberId));
      } else if (email) {
        query = query.eq("email", email.toLowerCase().trim());
      } else {
        query = query.eq("memberId", memberId);
      }

      const existing = await query.limit(1).find(DB_OPTIONS).catch(() => null);

      if (existing && existing.items && existing.items.length > 0) {
        // Upgrade existing enrollment record to ACTIVE with the new plan
        const item = existing.items[0];
        item.status = "ACTIVE";
        item.planName = planName;
        item.planType = "PAID_PLAN";
        await wixData.update("ProgramEnrollments", item, DB_OPTIONS).catch(() => null);
      } else {
        // Create an active umbrella plan enrollment
        await wixData.insert("ProgramEnrollments", {
          programId: "academic-all-access",
          courseTitle: "Academic All-Access Membership",
          category: "Academia",
          instructor: "UpSkill Expert Faculty",
          memberId: memberId,
          userId: memberId,
          email: email.toLowerCase().trim(),
          planName: planName,
          planType: "PAID_PLAN",
          price: price,
          status: "ACTIVE",
          progress: 0,
          completedSteps: 0,
          joinedDate: new Date()
        }, DB_OPTIONS).catch(() => null);
      }
    }
  } catch (err) {
    console.error("Error in wixPaidPlans_onPlanPurchased:", err);
  }
}

/**
 * Triggered when a payment status is updated via Wix Pay
 */
export async function wixPay_onPaymentUpdate(event) {
  try {
    const payment = event.payment || {};
    const status = (payment.status || "").toUpperCase();

    // If payment succeeded, ensure buyer has active status
    if (status === "SUCCESSFUL" || status === "PAID") {
      const email = (payment.userInfo && payment.userInfo.email) || "";
      const memberId = payment.memberId || "";

      if (email || memberId) {
        let q = wixData.query("ProgramEnrollments");
        if (email) q = q.eq("email", email.toLowerCase().trim());
        if (memberId) q = q.or(wixData.query("ProgramEnrollments").eq("memberId", memberId));

        const res = await q.find(DB_OPTIONS).catch(() => null);
        if (res && res.items) {
          for (const item of res.items) {
            if (item.status === "PENDING_PAYMENT") {
              item.status = "ACTIVE";
              await wixData.update("ProgramEnrollments", item, DB_OPTIONS).catch(() => null);
            }
          }
        }
      }
    }
  } catch (err) {
    console.error("Error in wixPay_onPaymentUpdate:", err);
  }
}
