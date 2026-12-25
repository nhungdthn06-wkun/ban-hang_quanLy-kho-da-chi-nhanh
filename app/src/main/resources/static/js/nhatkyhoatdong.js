document.addEventListener("DOMContentLoaded", async function () {
    const fromDate = document.getElementById("logFromDate");
    const toDate = document.getElementById("logToDate");
    const tableFilter = document.getElementById("logTableFilter");
    const actionFilter = document.getElementById("logActionFilter");
    const tbody = document.querySelector("#auditLogsTable tbody");

    if (fromDate) fromDate.value = "";
    if (toDate) toDate.value = "";

    let logs = [];

    function render() {
        const from = fromDate.value;
        const to = toDate.value;
        const tbl = tableFilter.value;
        const act = actionFilter.value;

        const filtered = logs.filter(l => {
            if (tbl && tbl !== "all" && l.TenBang !== tbl) return false;
            if (act && act !== "all" && l.HanhDong !== act) return false;
            const dStr = String(l.ThoiGian || "").slice(0, 10);
            if (from && dStr && dStr < from) return false;
            if (to && dStr && dStr > to) return false;
            return true;
        });

        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="7" style="text-align:center; color:#64748b; padding:18px;">Chưa có bản ghi nhật ký kiểm toán khớp bộ lọc.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(l => `
            <tr>
                <td>${DT02.formatDateShort(l.ThoiGian)}</td>
                <td>${DT02.esc(l.NguoiThucHien || "—")}</td>
                <td class="fw-medium">${DT02.esc(l.TenBang)}</td>
                <td><span class="badge badge-neutral">${DT02.esc(l.HanhDong)}</span></td>
                <td>${DT02.esc(l.KhoaBanGhi || "—")}</td>
                <td class="text-right" style="max-width:180px; overflow:hidden; text-overflow:ellipsis;">${DT02.esc(l.GiaTriCu || "—")}</td>
                <td class="text-right" style="max-width:180px; overflow:hidden; text-overflow:ellipsis;">${DT02.esc(l.GiaTriMoi || "—")}</td>
            </tr>
        `).join("");
    }

    [fromDate, toDate, tableFilter, actionFilter].forEach(el => el?.addEventListener("change", render));

    try {
        logs = await DT02.get("/api/bao-cao/nhat-ky-kiem-toan");
        const tables = [...new Set((logs || []).map(l => l.TenBang).filter(Boolean))];
        const actions = [...new Set((logs || []).map(l => l.HanhDong).filter(Boolean))];

        if (tableFilter && tables.length > 0) {
            tableFilter.innerHTML = `<option value="all">Tất cả</option>` + tables.map(t => `<option value="${DT02.esc(t)}">${DT02.esc(t)}</option>`).join("");
        }
        if (actionFilter && actions.length > 0) {
            actionFilter.innerHTML = `<option value="all">Tất cả</option>` + actions.map(a => `<option value="${DT02.esc(a)}">${DT02.esc(a)}</option>`).join("");
        }
        render();
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="7" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
    }
});
