document.addEventListener("DOMContentLoaded", async function () {
    const createForm = document.getElementById("createReturnForm");
    const invoiceSelect = document.getElementById("originalInvoiceSelect");
    const typeSelect = document.getElementById("requestTypeSelect");
    const dateInput = document.getElementById("requestDateInput");
    const reasonInput = document.getElementById("requestReasonInput");
    const itemsTableBody = createForm.querySelector("table tbody");
    const myRequestTableBody = document.querySelector("#myRequestTable tbody");

    if (dateInput) {
        dateInput.value = new Date().toISOString().slice(0, 10);
    }

    let currentItems = [];

    async function loadInvoiceItems(maHoaDon) {
        if (!maHoaDon) {
            itemsTableBody.innerHTML = `<tr><td colspan="3" style="color:#64748b;">Chọn hóa đơn để xem sản phẩm.</td></tr>`;
            return;
        }
        try {
            currentItems = await DT02.get(`/api/ban-hang/hoa-don/${maHoaDon}/chi-tiet`);
            if (!currentItems || currentItems.length === 0) {
                itemsTableBody.innerHTML = `<tr><td colspan="3" style="color:#64748b;">Hóa đơn không có dòng hàng.</td></tr>`;
                return;
            }
            itemsTableBody.innerHTML = currentItems.map(it => {
                const maxReturn = Number(it.SoLuongConDuocTra ?? it.SoLuong ?? 0);
                return `
                    <tr>
                        <td>${DT02.esc(it.TenSP)} <small style="color:#64748b;">(${DT02.esc(it.MaSP)})</small></td>
                        <td class="text-right">${DT02.formatNumber(it.SoLuong)} <small style="color:#64748b;">(còn ${DT02.formatNumber(maxReturn)})</small></td>
                        <td class="text-right">
                            <input type="number" class="qty-table-input" data-masp="${DT02.esc(it.MaSP)}" min="0" max="${maxReturn}" step="1" value="${maxReturn > 0 ? 1 : 0}" ${maxReturn <= 0 ? "disabled" : ""}>
                        </td>
                    </tr>
                `;
            }).join("");
        } catch (err) {
            itemsTableBody.innerHTML = `<tr><td colspan="3" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    async function loadMyRequests() {
        try {
            const rows = await DT02.get("/api/bao-cao/yeu-cau-doi-tra");
            const grouped = new Map();
            (rows || []).forEach(r => {
                if (!grouped.has(r.MaYeuCau)) grouped.set(r.MaYeuCau, r);
            });
            const list = [...grouped.values()];
            if (list.length === 0) {
                myRequestTableBody.innerHTML = `<tr><td colspan="4" style="text-align:center; color:#64748b; padding:14px;">Chưa có yêu cầu nào.</td></tr>`;
                return;
            }
            myRequestTableBody.innerHTML = list.map(r => `
                <tr>
                    <td class="fw-medium">YC-${String(r.MaYeuCau).padStart(4, "0")}</td>
                    <td>${r.LoaiYeuCau === "HUY" ? "Hủy đơn" : "Đổi trả"}</td>
                    <td>${DT02.esc(r.SoHoaDon)}</td>
                    <td>${DT02.statusBadge(r.TrangThai)}</td>
                </tr>
            `).join("");
        } catch (err) {
            myRequestTableBody.innerHTML = `<tr><td colspan="4" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    async function loadInvoices() {
        try {
            const invoices = await DT02.get("/api/ban-hang/hoa-don");
            const eligible = (invoices || []).filter(h =>
                h.TrangThai === "DA_THANH_TOAN" || h.TrangThai === "DOI_TRA_MOT_PHAN"
            );
            if (eligible.length === 0) {
                invoiceSelect.innerHTML = `<option value="">(Không có hóa đơn đã thanh toán)</option>`;
                itemsTableBody.innerHTML = `<tr><td colspan="3" style="color:#64748b;">Không có hóa đơn hợp lệ để đổi trả/hủy.</td></tr>`;
                return;
            }
            invoiceSelect.innerHTML = eligible.map(h =>
                `<option value="${h.MaHoaDon}">${DT02.esc(h.SoHoaDon)} · ${DT02.formatDateShort(h.NgayThanhToan || h.NgayLap)} · ${DT02.formatMoney(h.TongTien)}</option>`
            ).join("");
            await loadInvoiceItems(eligible[0].MaHoaDon);
        } catch (err) {
            invoiceSelect.innerHTML = `<option value="">Lỗi tải hóa đơn</option>`;
        }
    }

    invoiceSelect.addEventListener("change", () => loadInvoiceItems(invoiceSelect.value));

    createForm.addEventListener("submit", async function (e) {
        e.preventDefault();
        const maHoaDon = Number(invoiceSelect.value);
        if (!maHoaDon) {
            DT02.showToast("Vui lòng chọn hóa đơn gốc.", "error");
            return;
        }
        const loaiYeuCau = (typeSelect.value === "Hủy đơn" || typeSelect.value === "HUY") ? "HUY" : "DOI_TRA";
        const lyDo = reasonInput.value.trim();
        if (!lyDo) {
            DT02.showToast("Vui lòng nhập lý do.", "error");
            return;
        }

        let chiTietJson = null;
        if (loaiYeuCau === "DOI_TRA") {
            const selected = [];
            itemsTableBody.querySelectorAll("input[data-masp]").forEach(inp => {
                const sl = Number(inp.value || 0);
                if (sl > 0) selected.push({ MaSP: inp.dataset.masp, SoLuongTra: sl });
            });
            if (selected.length === 0) {
                DT02.showToast("Vui lòng nhập số lượng trả > 0 cho ít nhất 1 sản phẩm.", "error");
                return;
            }
            chiTietJson = JSON.stringify(selected);
        }

        try {
            const res = await DT02.post("/api/ban-hang/yeu-cau-doi-tra", {
                maHoaDon, loaiYeuCau, lyDo, chiTietJson
            });
            DT02.showToast(`Đã gửi yêu cầu YC-${String(res.maYeuCau).padStart(4, "0")} tới Quản lý chi nhánh!`, "success");
            reasonInput.value = "";
            await Promise.all([loadMyRequests(), loadInvoiceItems(maHoaDon)]);
        } catch (_) {}
    });

    await Promise.all([loadInvoices(), loadMyRequests()]);
});
