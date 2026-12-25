document.addEventListener("DOMContentLoaded", async function () {
    const filterTabs = document.querySelectorAll("#myInvoiceFilterTabs .filter-tab");
    const tbody = document.querySelector("#myInvoiceTable tbody");

    let invoices = [];
    let currentStatus = "all";

    function mapStatusKey(trangThai) {
        const s = String(trangThai || "").toUpperCase();
        if (s === "DA_THANH_TOAN") return "completed";
        if (s === "DA_HUY") return "cancelled";
        if (s === "DA_DOI_TRA" || s === "DOI_TRA_MOT_PHAN") return "returned";
        return "pending";
    }

    function render() {
        const filtered = invoices.filter(inv => currentStatus === "all" || mapStatusKey(inv.TrangThai) === currentStatus);
        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="7" style="text-align:center; color:#64748b; padding:18px;">Chưa có hóa đơn nào.</td></tr>`;
            return;
        }
        tbody.innerHTML = filtered.map(inv => `
            <tr data-status="${mapStatusKey(inv.TrangThai)}">
                <td class="fw-medium">${DT02.esc(inv.SoHoaDon)}</td>
                <td>${DT02.formatDateShort(inv.NgayThanhToan || inv.NgayLap)}</td>
                <td>${DT02.esc(inv.TenKhachHang)}</td>
                <td class="text-right fw-medium">${Number(inv.TongTien || 0).toLocaleString("vi-VN")} <u>đ</u></td>
                <td style="padding-left: 20px;">${DT02.esc(DT02.paymentLabel(inv.HinhThucThanhToan))}</td>
                <td>${DT02.statusBadge(inv.TrangThai)}</td>
                <td class="text-right"><a href="javascript:void(0)" class="link-action btn-view-invoice" data-id="${inv.MaHoaDon}">Xem</a></td>
            </tr>
        `).join("");

        tbody.querySelectorAll(".btn-view-invoice").forEach(btn => {
            btn.addEventListener("click", async function () {
                const id = this.dataset.id;
                const inv = invoices.find(x => String(x.MaHoaDon) === String(id));
                try {
                    const items = await DT02.get(`/api/ban-hang/hoa-don/${id}/chi-tiet`);
                    const lines = (items || []).map(i =>
                        `- ${i.MaSP} (${i.TenSP}): SL ${DT02.formatNumber(i.SoLuong)} × ${DT02.formatMoney(i.DonGiaBan)} (Đã trả: ${DT02.formatNumber(i.SoLuongDaTra)})`
                    ).join("\n");
                    alert(`Chi tiết hóa đơn ${inv.SoHoaDon}\nKhách hàng: ${inv.TenKhachHang}\nTổng tiền: ${DT02.formatMoney(inv.TongTien)}\n\n${lines || "(Trống)"}`);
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

    try {
        const [me, all] = await Promise.all([DT02.me(), DT02.get("/api/ban-hang/hoa-don")]);
        const myId = me.user && me.user.MaNV;
        const mine = (all || []).filter(h => h.NguoiLap === myId);
        invoices = mine.length > 0 ? mine : (all || []);
        render();
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="7" style="color:#dc2626; padding:18px;">Lỗi tải dữ liệu: ${DT02.esc(err.message)}</td></tr>`;
    }
});
