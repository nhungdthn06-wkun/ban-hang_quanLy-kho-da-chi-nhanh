document.addEventListener("DOMContentLoaded", async function () {
    const kpiCards = document.querySelectorAll(".kpi-card .kpi-value");
    const kpiTrends = document.querySelectorAll(".kpi-card .kpi-trend");
    const tableBody = document.querySelector(".data-table tbody");
    const charts = document.querySelectorAll(".bar-chart-area");

    try {
        const branches = await DT02.get("/api/bao-cao/tong-hop-chi-nhanh");
        if (!branches || branches.length === 0) {
            if (tableBody) tableBody.innerHTML = `<tr><td colspan="4" style="text-align:center; color:#64748b; padding:18px;">Chưa có dữ liệu tổng hợp chi nhánh.</td></tr>`;
            return;
        }

        const totalRev = branches.reduce((s, b) => s + Number(b.DoanhThuThuan || 0), 0);
        const totalOrders = branches.reduce((s, b) => s + Number(b.SoHoaDon || 0), 0);
        const avg = totalOrders > 0 ? Math.round(totalRev / totalOrders) : 0;
        const top = branches[0];

        if (kpiCards[0]) kpiCards[0].innerHTML = `${totalRev.toLocaleString("vi-VN")} <u>đ</u>`;
        if (kpiCards[1]) kpiCards[1].textContent = top.TenChiNhanh || top.MaChiNhanh;
        if (kpiTrends[1]) kpiTrends[1].innerHTML = `${Number(top.DoanhThuThuan || 0).toLocaleString("vi-VN")} <u>đ</u>`;
        if (kpiCards[2]) kpiCards[2].textContent = totalOrders.toLocaleString("vi-VN");
        if (kpiCards[3]) kpiCards[3].innerHTML = `${avg.toLocaleString("vi-VN")} <u>đ</u>`;

        if (tableBody) {
            tableBody.innerHTML = branches.map(b => {
                const rev = Number(b.DoanhThuThuan || 0);
                const pct = totalRev > 0 ? Math.round((rev / totalRev) * 100) : 0;
                return `
                    <tr>
                        <td class="fw-medium">${DT02.esc(b.TenChiNhanh)} (${DT02.esc(b.MaChiNhanh)})</td>
                        <td class="text-right">${Number(b.SoHoaDon || 0).toLocaleString("vi-VN")}</td>
                        <td class="text-right fw-medium">${rev.toLocaleString("vi-VN")} <u>đ</u></td>
                        <td class="text-right">${pct}%</td>
                    </tr>
                `;
            }).join("");
        }

        if (charts[0]) {
            const maxRev = Math.max(...branches.map(b => Number(b.DoanhThuThuan || 0)), 1);
            charts[0].innerHTML = branches.map(b => {
                const rev = Number(b.DoanhThuThuan || 0);
                const h = Math.max(12, Math.round((rev / maxRev) * 155));
                return `
                    <div class="bar-col-group" style="width: 110px;">
                        <div class="bar-rect" style="height: ${h}px; width: 42px;" title="${rev.toLocaleString("vi-VN")} đ"></div>
                        <div class="bar-meta">
                            <span class="bar-month">${DT02.esc(b.TenChiNhanh)}</span>
                            <span class="bar-number">${(rev / 1000000).toFixed(1)} tr</span>
                        </div>
                    </div>
                `;
            }).join("");
        }
    } catch (err) {
        if (tableBody) tableBody.innerHTML = `<tr><td colspan="4" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
    }
});
