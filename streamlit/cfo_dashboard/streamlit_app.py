# CFO dashboard: Supplier Risk Exposure
# The hook and payoff of the 90-minute session (docs/PREWORK_GUIDE.md, Part B step 8).
# The app runs with its owner's rights (WS_FINANCE_CONSUMER), so it sees exactly what Finance may see:
#   Tile A  the legacy central report (all orders), always available
#   Tile B  Finance's data product DP_FINANCIAL_EXPOSURE_V1 (open orders):
#           "not yet available" before Lab 3, 13.33% after it, "revoked" during the Lab 5 revoke.
import streamlit as st

st.set_page_config(page_title="Supplier Risk Exposure - CFO view", layout="wide")

LEGACY_SQL = "SELECT * FROM WS_DM_ADMIN.LEGACY_REPORTS.VW_CFO_EXPOSURE_SUMMARY"
PRODUCT_SQL = """
SELECT RISK_CATEGORY,
       SUM(OPEN_ORDERS)::INT          AS OPEN_ORDERS,
       COUNT(*)                       AS SUPPLIERS,
       SUM(OPEN_ORDER_VALUE)::FLOAT   AS OPEN_ORDER_VALUE
FROM WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1
GROUP BY RISK_CATEGORY
"""
RISK_ORDER = ["CRITICAL", "HIGH", "MEDIUM", "LOW"]

conn = st.connection("snowflake")


def money(v):
    return f"{v:,.2f}"


def product_state(error_text):
    """Turn a query error on Finance's product into a state the audience understands."""
    if "expansion" in error_text.lower() or "listing" in error_text.lower():
        return "revoked"
    return "not_built"


st.title("Supplier Risk Exposure")
st.caption("How much of our order value sits with HIGH or CRITICAL risk suppliers?  |  All data is synthetic; values are illustrative monetary units.")

left, right = st.columns(2, border=True)

with left:
    st.subheader("A. Central report today")
    st.caption("WS_DM_ADMIN.LEGACY_REPORTS.VW_SUPPLIER_RISK, built by the central team")
    legacy = conn.query(LEGACY_SQL, ttl=0).iloc[0]
    st.metric("Exposure", f"{float(legacy['EXPOSURE_PCT']):.2f}%")
    a, b = st.columns(2)
    a.metric("Orders counted", f"{int(legacy['ORDERS_COUNTED'])} (open and closed)")
    b.metric("HIGH + CRITICAL value", money(float(legacy["HIGH_CRITICAL_VALUE"])))
    st.caption(f"Total order value {money(float(legacy['TOTAL_ORDER_VALUE']))}")


def render_product():
    st.subheader("B. Finance data product")
    st.caption("WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1, built by Finance from three published products")
    try:
        df = conn.query(PRODUCT_SQL, ttl=0)
    except Exception as exc:  # the product does not exist yet, or a source listing was revoked
        if product_state(str(exc)) == "revoked":
            st.error("**Access revoked by the data owner.** A source data product is no longer shared with Finance.")
        else:
            st.info("**Not yet available.** Finance has no access to Procurement's SAP data and no data product yet.")
        return
    total = df["OPEN_ORDER_VALUE"].sum()
    exposed = df.loc[df["RISK_CATEGORY"].isin(["HIGH", "CRITICAL"]), "OPEN_ORDER_VALUE"].sum()
    st.metric("Exposure", f"{100 * exposed / total:.2f}%")
    a, b = st.columns(2)
    a.metric("Orders counted", f"{int(df['OPEN_ORDERS'].sum())} (open only)")
    b.metric("HIGH + CRITICAL value", money(exposed))
    df["SHARE_PCT"] = (100 * df["OPEN_ORDER_VALUE"] / total).round(2)
    df["ORDER"] = df["RISK_CATEGORY"].apply(lambda c: RISK_ORDER.index(c) if c in RISK_ORDER else 99)
    df = df.sort_values("ORDER").drop(columns="ORDER")
    st.bar_chart(df, x="RISK_CATEGORY", y="OPEN_ORDER_VALUE", horizontal=True)
    st.dataframe(df, hide_index=True, use_container_width=True)
    st.caption(f"Total open order value {money(total)}. No SAP table was copied to build this.")


with right:
    # Re-run this tile every 10 seconds so the revoke and restore in the governance demo appear without a click
    if hasattr(st, "fragment"):
        st.fragment(run_every="10s")(render_product)()
    else:
        render_product()

if st.button("Refresh"):
    st.rerun()
