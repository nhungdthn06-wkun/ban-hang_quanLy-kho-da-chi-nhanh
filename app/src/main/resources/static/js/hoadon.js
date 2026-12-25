document.addEventListener("DOMContentLoaded", async function () {
    const filterTabs = document.querySelectorAll("#invoiceFilterTabs .filter-tab");
    const searchInput = document.getElementById("invoiceSearchInput");
    const tbody = document.querySelector("#invoiceTable tbody");

    let allInvoices = [];
    let currentStatus = "all";

    function mapStatusKey(trangThai) {
        const s = String(trangThai || "").toUpperCase();
        if (s === "DA_THANH_TOAN") return "completed";
        if (s === "DA_HUY") return "cancelled";
        if (s === "DA_DOI_TRA" || s === "DOI_TRA_MOT_PHAN") return "returned";
        return "pending";
    }

    function render() {
        const keyword = (searchInput.value || "").trim().toLowerCase();
        const filtered = allInvoices.filter(inv => {
            const st = mapStatusKey(inv.TrangThai);
            const matchSt = currentStatus === "all" || st === currentStatus;
            const text = `${inv.SoHoaDon || ""} ${inv.TenKhachHang || ""} ${inv.MaKho || ""}`.toLowerCase();
            return matchSt && text.includes(keyword);
        });

        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="7" style="text-align:center; color:#64748b; padding:18px;">Không có hóa đơn phù hợp.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(inv => `
            <tr class="clickable-row" data-id="${inv.MaHoaDon}" data-status="${mapStatusKey(inv.TrangThai)}">
                <td class="fw-medium">${DT02.esc(inv.SoHoaDon)}</td>
                <td>${DT02.formatDateShort(inv.NgayThanhToan || inv.NgayLap)}</td>
                <td>${DT02.esc(inv.TenKhachHang)}</td>
                <td>
                    <span class="staff-cell">
                        <span class="mini-avatar">${DT02.esc(DT02.initials(inv.TenNguoiLap))}</span>
                        ${DT02.esc(inv.TenNguoiLap)}
                    </span>
                </td>
                <td class="text-right fw-medium">${Number(inv.TongTien || 0).toLocaleString("vi-VN")} <u>đ</u></td>
                <td style="padding-left: 20px;">${DT02.esc(DT02.paymentLabel(inv.HinhThucThanhToan))}</td>
                <td>${DT02.statusBadge(inv.TrangThai)}</td>
            </tr>
        `).join("");

        tbody.querySelectorAll("tr[data-id]").forEach(row => {
            row.addEventListener("click", async function () {
                const id = this.dataset.id;
                const inv = allInvoices.find(x => String(x.MaHoaDon) === String(id));
                try {
                    const items = await DT02.get(`/api/ban-hang/hoa-don/${id}/chi-tiet`);
                    const lines = (items || []).map(i =>
                        `- ${i.MaSP} (${i.TenSP}): ${DT02.formatNumber(i.SoLuong)} × ${DT02.formatMoney(i.DonGiaBan)} = ${DT02.formatMoney(i.ThanhTien)}`
                    ).join("\n");
                    alert(`Hóa đơn ${inv.SoHoaDon} (Kho ${inv.MaKho})\nKhách hàng: ${inv.TenKhachHang}\nTổng tiền: ${DT02.formatMoney(inv.TongTien)}\n\nChi tiết:\n${lines || "(Không có dòng hàng)"}`);
                } catch (_) {}
            });
        });
    }

    filterTabs.forEach(tab => {
        tab.addEventListener("click", function () {
            filterTabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");
            currentStatus = this.getAttribute("data-status");
            render();
        });
    });

    searchInput.addEventListener("input", render);

    try {
        allInvoices = await DT02.get("/api/ban-hang/hoa-don");
        render();
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="7" style="color:#dc2626; padding:18px;">Lỗi tải hóa đơn: ${DT02.esc(err.message)}</td></tr>`;
    }
});
