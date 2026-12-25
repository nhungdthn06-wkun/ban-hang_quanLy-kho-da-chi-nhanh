document.addEventListener("DOMContentLoaded", async function () {
    const docCodeInput = document.getElementById("importDocCode");
    const warehouseSelect = document.getElementById("importWarehouse");
    const supplierSelect = document.getElementById("importSupplier");
    const dateInput = document.getElementById("importDate");
    const tbody = document.querySelector("#importItemsTable tbody");
    const btnAddRow = document.getElementById("btnAddImportRow");
    const totalQtyEl = document.getElementById("importTotalQty");
    const totalAmountEl = document.getElementById("importTotalAmount");
    const btnSaveDraft = document.getElementById("btnSaveDraft");
    const btnSubmitApproval = document.getElementById("btnSubmitApproval");

    if (dateInput) dateInput.value = new Date().toISOString().slice(0, 10);
    if (docCodeInput) { docCodeInput.value = "(Tự sinh khi lưu)"; docCodeInput.readOnly = true; }

    let products = [];
    let categories = new Map();
    let currentMaPhieuNhap = null;

    function recalcSummary() {
        let totalQty = 0, totalAmount = 0;
        tbody.querySelectorAll("tr").forEach(tr => {
            const qty = Number(tr.querySelector(".imp-qty")?.value || 0);
            const price = Number(tr.querySelector(".imp-price")?.value || 0);
            const lineTotal = qty * price;
            const totalCell = tr.querySelector(".imp-line-total");
            if (totalCell) totalCell.textContent = lineTotal.toLocaleString("vi-VN");
            totalQty += qty;
            totalAmount += lineTotal;
        });
        totalQtyEl.textContent = DT02.formatNumber(totalQty);
        totalAmountEl.innerHTML = `${totalAmount.toLocaleString("vi-VN")} <u>đ</u>`;
    }

    function addRow(defaultSku, defaultQty = 10, defaultPrice = 500000) {
        if (products.length === 0) return;
        const selected = products.find(p => p.maSP === defaultSku) || products[0];
        const tr = document.createElement("tr");
        tr.innerHTML = `
            <td>
                <select class="form-control imp-sku" style="min-width:130px;">
                    ${products.map(p => `<option value="${DT02.esc(p.maSP)}" ${p.maSP === selected.maSP ? "selected" : ""}>${DT02.esc(p.maSP)}</option>`).join("")}
                </select>
            </td>
            <td class="imp-name">${DT02.esc(selected.tenSP)}</td>
            <td class="imp-cat">${DT02.esc(categories.get(selected.maDanhMuc) || ("DM #" + selected.maDanhMuc))}</td>
            <td class="imp-dvt">${DT02.esc(selected.maDVT || "CAI")}</td>
            <td class="text-right"><input type="number" class="qty-table-input imp-qty" min="1" step="1" value="${defaultQty}"></td>
            <td class="text-right"><input type="number" class="qty-table-input imp-price" style="width:110px;" min="1000" step="1000" value="${defaultPrice}"></td>
            <td class="text-right fw-medium">
                <span class="imp-line-total">0</span>
                <button type="button" class="btn-outline imp-del" style="margin-left:6px; padding:1px 6px; color:#dc2626;">×</button>
            </td>
        `;
        tr.querySelector(".imp-sku").addEventListener("change", function () {
            const p = products.find(x => x.maSP === this.value);
            if (!p) return;
            tr.querySelector(".imp-name").textContent = p.tenSP;
            tr.querySelector(".imp-cat").textContent = categories.get(p.maDanhMuc) || ("DM #" + p.maDanhMuc);
            tr.querySelector(".imp-dvt").textContent = p.maDVT || "CAI";
        });
        tr.querySelector(".imp-qty").addEventListener("input", recalcSummary);
        tr.querySelector(".imp-price").addEventListener("input", recalcSummary);
        tr.querySelector(".imp-del").addEventListener("click", () => { tr.remove(); recalcSummary(); });
        tbody.appendChild(tr);
        recalcSummary();
    }

    function collectItems() {
        const items = [];
        const seen = new Set();
        tbody.querySelectorAll("tr").forEach(tr => {
            const MaSP = tr.querySelector(".imp-sku")?.value;
            const SoLuong = Number(tr.querySelector(".imp-qty")?.value || 0);
            const DonGiaNhap = Number(tr.querySelector(".imp-price")?.value || 0);
            if (MaSP && SoLuong > 0 && DonGiaNhap > 0 && !seen.has(MaSP)) {
                seen.add(MaSP);
                items.push({ MaSP, SoLuong, DonGiaNhap });
            }
        });
        return items;
    }

    async function saveDraft() {
        const maKho = warehouseSelect.value;
        const maNCC = supplierSelect.value;
        const items = collectItems();
        if (!maKho || !maNCC) {
            DT02.showToast("Vui lòng chọn kho nhập và nhà cung cấp.", "error");
            return null;
        }
        if (items.length === 0) {
            DT02.showToast("Vui lòng thêm ít nhất 1 dòng sản phẩm hợp lệ.", "error");
            return null;
        }
        if (!currentMaPhieuNhap) {
            const created = await DT02.post("/api/phieu-kho/phieu-nhap", { maKho, maNCC });
            currentMaPhieuNhap = created.maPhieuNhap;
            if (docCodeInput) docCodeInput.value = `PN #${currentMaPhieuNhap}`;
        }
        await DT02.post(`/api/phieu-kho/phieu-nhap/${currentMaPhieuNhap}/chi-tiet`, {
            chiTietJson: JSON.stringify(items)
        });
        return currentMaPhieuNhap;
    }

    btnAddRow.addEventListener("click", () => addRow());

    btnSaveDraft.addEventListener("click", async function () {
        try {
            const id = await saveDraft();
            if (id) DT02.showToast(`Đã lưu nháp phiếu nhập #${id} vào CSDL!`, "success");
        } catch (_) {}
    });

    btnSubmitApproval.addEventListener("click", async function () {
        try {
            const id = await saveDraft();
            if (!id) return;
            await DT02.post(`/api/phieu-kho/phieu-nhap/${id}/gui-duyet`);
            DT02.showToast(`Đã gửi duyệt phiếu nhập #${id} tới Quản lý kho!`, "success");
            currentMaPhieuNhap = null;
            if (docCodeInput) docCodeInput.value = "(Tự sinh khi lưu)";
            tbody.innerHTML = "";
            addRow();
        } catch (_) {}
    });

    try {
        const [me, spList, dmList, nccList] = await Promise.all([
            DT02.me(),
            DT02.get("/api/danh-muc/san-pham"),
            DT02.get("/api/danh-muc/danh-muc-sp"),
            DT02.get("/api/danh-muc/nha-cung-cap")
        ]);
        products = spList || [];
        categories = new Map((dmList || []).map(d => [d.maDanhMuc, d.tenDanhMuc]));

        const warehouses = me.warehouses || [];
        if (warehouses.length > 0) {
            warehouseSelect.innerHTML = warehouses.map(w =>
                `<option value="${DT02.esc(w.MaKho)}">${DT02.esc(w.MaKho)} – ${DT02.esc(w.TenKho)}</option>`
            ).join("");
        }
        if (nccList && nccList.length > 0) {
            supplierSelect.innerHTML = nccList.map(n =>
                `<option value="${DT02.esc(n.maNCC)}">${DT02.esc(n.maNCC)} – ${DT02.esc(n.tenNCC)}</option>`
            ).join("");
        }

        tbody.innerHTML = "";
        if (products.length > 0) addRow(products[0].maSP, 10, 500000);
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="7" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
    }
});
