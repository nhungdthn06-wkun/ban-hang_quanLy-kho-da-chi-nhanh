document.addEventListener("DOMContentLoaded", async function () {
    const whFilter = document.getElementById("branchReportWarehouseFilter");
    const kpiRev = document.getElementById("kpiBranchRevenue");
    const kpiOrders = document.getElementById("kpiBranchOrders");
    const kpiAvg = document.getElementById("kpiBranchAvg");
    const kpiSub = document.getElementById("kpiBranchSub");
    const tableBody = document.querySelector("#branchWarehousesRevenueTable tbody");
    const barChartArea = document.querySelector(".bar-chart-area");

    let dailyRows = [];
    let warehouses = [];

    function render() {
        const selectedKho = whFilter.value;
        const filtered = dailyRows.filter(r => selectedKho === "all" || r.MaKho === selectedKho);

        const totalRev = filtered.reduce((s, r) => s + Number(r.DoanhThuThuan || 0), 0);
        const totalOrders = filtered.reduce((s, r) => s + Number(r.SoHoaDon || 0), 0);
        const avg = totalOrders > 0 ? Math.round(totalRev / totalOrders) : 0;

        if (kpiRev) kpiRev.innerHTML = `${totalRev.toLocaleString("vi-VN")} <u>đ</u>`;
        if (kpiOrders) kpiOrders.textContent = totalOrders.toLocaleString("vi-VN");
        if (kpiAvg) kpiAvg.innerHTML = `${avg.toLocaleString("vi-VN")} <u>đ</u>`;
        if (kpiSub) kpiSub.textContent = selectedKho === "all" ? "Tất cả kho trong phạm vi" : `Kho ${selectedKho}`;

        // Group by warehouse
        const byKho = new Map();
        dailyRows.forEach(r => {
            const cur = byKho.get(r.MaKho) || { maKho: r.MaKho, orders: 0, rev: 0 };
            cur.orders += Number(r.SoHoaDon || 0);
            cur.rev += Number(r.DoanhThuThuan || 0);
            byKho.set(r.MaKho, cur);
        });
        const allRev = [...byKho.values()].reduce((s, x) => s + x.rev, 0);
        const nameMap = new Map(warehouses.map(w => [w.MaKho, w.TenKho]));

        const khoRows = [...byKho.values()].filter(x => selectedKho === "all" || x.maKho === selectedKho);
        if (khoRows.length === 0) {
            tableBody.innerHTML = `<tr><td colspan="5" style="text-align:center; color:#64748b; padding:18px;">Chưa có dữ liệu doanh thu trong 90 ngày gần nhất.</td></tr>`;
        } else {
            tableBody.innerHTML = khoRows.map(x => {
                const pct = allRev > 0 ? Math.round((x.rev / allRev) * 100) : 0;
                return `
                    <tr data-kho="${DT02.esc(x.maKho)}">
                        <td class="fw-medium">${DT02.esc(x.maKho)}</td>
                        <td>${DT02.esc(nameMap.get(x.maKho) || x.maKho)}</td>
                        <td class="text-right">${x.orders.toLocaleString("vi-VN")}</td>
                        <td class="text-right fw-medium">${x.rev.toLocaleString("vi-VN")} <u>đ</u></td>
                        <td class="text-right">${pct}%</td>
                    </tr>
                `;
            }).join("");
        }

        // Update bar chart with recent 6 days/dates
        if (barChartArea) {
            const byDate = new Map();
            filtered.forEach(r => {
                const key = String(r.Ngay || "").slice(0, 10);
                byDate.set(key, (byDate.get(key) || 0) + Number(r.DoanhThuThuan || 0));
            });
            const points = [...byDate.entries()].sort((a, b) => a[0].localeCompare(b[0])).slice(-6);
            if (points.length > 0) {
                const maxVal = Math.max(...points.map(p => p[1]), 1);
                barChartArea.innerHTML = points.map(([dateStr, val]) => {
                    const h = Math.max(12, Math.round((val / maxVal) * 150));
                    const label = dateStr.slice(5).split("-").reverse().join("/");
                    const mVal = (val / 1000000).toFixed(1);
                    return `
                        <div class="bar-col-group">
                            <div class="bar-rect" style="height: ${h}px;" title="${val.toLocaleString("vi-VN")} đ"></div>
                            <div class="bar-meta">
                                <span class="bar-month">${DT02.esc(label)}</span>
                                <span class="bar-number">${mVal} tr</span>
                            </div>
                        </div>
                    `;
                }).join("");
            }
        }
    }

    whFilter?.addEventListener("change", render);

    try {
        const [me, rev] = await Promise.all([
            DT02.me(),
            DT02.get("/api/bao-cao/doanh-thu-ngay?soNgay=90")
        ]);
        warehouses = me.warehouses || [];
        dailyRows = rev || [];

        if (whFilter && warehouses.length > 0) {
            whFilter.innerHTML =
                `<option value="all">Tất cả kho (${warehouses.length})</option>` +
                warehouses.map(w => `<option value="${DT02.esc(w.MaKho)}">${DT02.esc(w.MaKho)} – ${DT02.esc(w.TenKho)}</option>`).join("");
        }
        render();
    } catch (err) {
        if (tableBody) tableBody.innerHTML = `<tr><td colspan="5" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
    }
});
