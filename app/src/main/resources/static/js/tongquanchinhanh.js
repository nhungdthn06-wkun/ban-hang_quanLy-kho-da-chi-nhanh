document.addEventListener("DOMContentLoaded", async function () {
    const kpiValues = document.querySelectorAll(".kpi-card .kpi-value");
    const kpiTrends = document.querySelectorAll(".kpi-card .kpi-trend");
    const barChartArea = document.querySelector(".bar-chart-area");
    const recentTableBody = document.querySelector(".data-table tbody");

    try {
        const [doanhThu, canhBao, choDuyet, hoaDon] = await Promise.all([
            DT02.get("/api/bao-cao/doanh-thu-ngay?soNgay=30"),
            DT02.get("/api/bao-cao/canh-bao-sap-het"),
            DT02.get("/api/bao-cao/phieu-cho-duyet"),
            DT02.get("/api/ban-hang/hoa-don")
        ]);

        const totalRev = (doanhThu || []).reduce((s, r) => s + Number(r.DoanhThuThuan || 0), 0);
        const totalOrders = (doanhThu || []).reduce((s, r) => s + Number(r.SoHoaDon || 0), 0);

        if (kpiValues[0]) kpiValues[0].innerHTML = `${totalRev.toLocaleString("vi-VN")} <u>đ</u>`;
        if (kpiTrends[0]) kpiTrends[0].textContent = "Tổng 30 ngày gần nhất";
        if (kpiValues[1]) kpiValues[1].textContent = totalOrders.toLocaleString("vi-VN");
        if (kpiValues[2]) kpiValues[2].textContent = String((choDuyet || []).length);
        if (kpiValues[3]) kpiValues[3].textContent = `${(canhBao || []).length} SKU`;

        // Bar chart 7 days
        if (barChartArea && doanhThu && doanhThu.length > 0) {
            const byDate = new Map();
            doanhThu.forEach(r => {
                const k = String(r.Ngay || "").slice(0, 10);
                byDate.set(k, (byDate.get(k) || 0) + Number(r.DoanhThuThuan || 0));
            });
            const pts = [...byDate.entries()].sort((a, b) => a[0].localeCompare(b[0])).slice(-7);
            const maxV = Math.max(...pts.map(p => p[1]), 1);
            barChartArea.innerHTML = pts.map(([d, v]) => {
                const h = Math.max(12, Math.round((v / maxV) * 140));
                const lbl = d.slice(5).split("-").reverse().join("/");
                return `
                    <div class="bar-col-group">
                        <div class="bar-rect" style="height:${h}px;" title="${v.toLocaleString("vi-VN")} đ"></div>
                        <div class="bar-meta">
                            <span class="bar-month">${DT02.esc(lbl)}</span>
                            <span class="bar-number">${(v / 1000000).toFixed(1)} tr</span>
                        </div>
                    </div>
                `;
            }).join("");
        }

        // Low stock card
        const lowStockCard = document.querySelectorAll(".dashboard-grid .card")[1];
        if (lowStockCard) {
            const header = lowStockCard.querySelector(".card-header");
            const rowsHtml = (canhBao || []).slice(0, 5).map(c => `
                <div class="low-stock-row">
                    <div>
                        <div class="fw-medium" style="font-size: 13.5px;">${DT02.esc(c.TenSP)}</div>
                        <div class="text-muted" style="font-size: 12px;">${DT02.esc(c.MaSP)} · ${DT02.esc(c.MaKho)}</div>
                    </div>
                    <span class="badge badge-danger">Còn ${DT02.formatNumber(c.SoLuongTon)}</span>
                </div>
            `).join("") || `<div style="color:#64748b; padding:12px 0;">Không có sản phẩm dưới ngưỡng cảnh báo.</div>`;
            lowStockCard.innerHTML = (header ? header.outerHTML : "") + rowsHtml;
        }

        // Recent invoices table
        if (recentTableBody) {
            const recent = (hoaDon || []).slice(0, 6);
            if (recent.length === 0) {
                recentTableBody.innerHTML = `<tr><td colspan="6" style="text-align:center; color:#64748b; padding:16px;">Chưa có hóa đơn.</td></tr>`;
            } else {
                recentTableBody.innerHTML = recent.map(h => `
                    <tr>
                        <td class="fw-medium">${DT02.esc(h.SoHoaDon)}</td>
                        <td>${DT02.formatDateShort(h.NgayThanhToan || h.NgayLap)}</td>
                        <td>${DT02.esc(h.MaKho)}</td>
                        <td>${DT02.esc(h.TenNguoiLap)}</td>
                        <td class="text-right fw-medium">${Number(h.TongTien || 0).toLocaleString("vi-VN")} <u>đ</u></td>
                        <td style="padding-left: 14px;">${DT02.statusBadge(h.TrangThai)}</td>
                    </tr>
                `).join("");
            }
        }
    } catch (err) {
        DT02.showToast("Lỗi tải tổng quan: " + err.message, "error");
    }
});
