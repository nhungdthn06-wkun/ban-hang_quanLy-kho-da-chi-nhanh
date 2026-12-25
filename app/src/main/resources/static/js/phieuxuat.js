document.addEventListener("DOMContentLoaded", async function () {
    const docCodeInput = document.getElementById("exportDocCode");
    const warehouseSelect = document.getElementById("exportWarehouse");
    const typeSelect = document.getElementById("exportType");
    const supplierSelect = document.getElementById("exportSupplier");
    const dateInput = document.getElementById("exportDate");
    const tbody = document.querySelector("#exportItemsTable tbody");
    const btnAddRow = document.getElementById("btnAddExportRow");
    const btnSaveDraft = document.getElementById("btnSaveDraft");
    const btnSubmitApproval = document.getElementById("btnSubmitApproval");

    if (dateInput) dateInput.value = new Date().toISOString().slice(0, 10);
    if (docCodeInput) { docCodeInput.value = "(Tự sinh khi lưu)"; docCodeInput.readOnly = true; }

    typeSelect.innerHTML = `
        <option value="HUY_HONG">Hủy hỏng (HUY_HONG)</option>
        <option value="HAO_HUT">Hao hụt (HAO_HUT)</option>
        <option value="TRA_NCC">Trả hàng nhà cung cấp (TRA_NCC)</option>
    `;

    let stockByWarehouse = [];
    let currentMaPhieuXuat = null;

    function getStockForCurrentKho() {
        const kho = warehouseSelect.value;
        return stockByWarehouse.filter(s => s.MaKho === kho);
    }

    function addRow(defaultSku) {
        const list = getStockForCurrentKho();
        if (list.length === 0) {
            DT02.showToast("Kho hiện tại chưa có sản phẩm tồn kho.", "error");
            return;
        }
        const selected = list.find(s => s.MaSP === defaultSku) || list[0];
        const tr = document.createElement("tr");
        tr.innerHTML = `
            <td>
                <select class="form-control exp-sku" style="min-width:130px;">
                    ${list.map(s => `<option value="${DT02.esc(s.MaSP)}" ${s.MaSP === selected.MaSP ? "selected" : ""}>${DT02.esc(s.MaSP)}</option>`).join("")}
                </select>
            </td>
            <td class="exp-name">${DT02.esc(selected.TenSP)}</td>
            <td class="text-right exp-ton">${DT02.formatNumber(selected.SoLuongTon)}</td>
            <td class="text-right">
                <input type="number" class="qty-table-input exp-qty" min="1" step="1" value="1">
            </td>
            <td style="padding-left: 16px;">
                <input type="text" class="qty-table-input" style="width: 150px;" placeholder="Ghi chú">
                <button type="button" class="btn-outline exp-del" style="margin-left:6px; padding:1px 6px; color:#dc2626;">×</button>
            </td>
        `;
        tr.querySelector(".exp-sku").addEventListener("change", function () {
            const s = list.find(x => x.MaSP === this.value);
            if (!s) return;
            tr.querySelector(".exp-name").textContent = s.TenSP;
            tr.querySelector(".exp-ton").textContent = DT02.formatNumber(s.SoLuongTon);
        });
        tr.querySelector(".exp-del").addEventListener("click", () => tr.remove());
        tbody.appendChild(tr);
    }

    function collectItems() {
        const items = [];
        const seen = new Set();
        tbody.querySelectorAll("tr").forEach(tr => {
            const MaSP = tr.querySelector(".exp-sku")?.value;
            const SoLuong = Number(tr.querySelector(".exp-qty")?.value || 0);
            if (MaSP && SoLuong > 0 && !seen.has(MaSP)) {
                seen.add(MaSP);
                items.push({ MaSP, SoLuong });
            }
        });
        return items;
    }

    async function saveDraft() {
        const maKho = warehouseSelect.value;
        const loaiXuat = typeSelect.value;
        const maNCC = loaiXuat === "TRA_NCC" ? (supplierSelect.value || null) : null;
        const items = collectItems();
        if (!maKho) {
            DT02.showToast("Vui lòng chọn kho xuất.", "error");
            return null;
        }
        if (items.length === 0) {
            DT02.showToast("Vui lòng thêm ít nhất 1 dòng sản phẩm xuất.", "error");
            return null;
        }
        if (!currentMaPhieuXuat) {
            const created = await DT02.post("/api/phieu-kho/phieu-xuat", { maKho, loaiXuat, maNCC });
            currentMaPhieuXuat = created.maPhieuXuat;
            if (docCodeInput) docCodeInput.value = `PX #${currentMaPhieuXuat}`;
        }
        await DT02.post(`/api/phieu-kho/phieu-xuat/${currentMaPhieuXuat}/chi-tiet`, {
            chiTietJson: JSON.stringify(items)
        });
        return currentMaPhieuXuat;
    }

    btnAddRow.addEventListener("click", () => addRow());
    warehouseSelect.addEventListener("change", () => {
        tbody.innerHTML = "";
        if (getStockForCurrentKho().length > 0) addRow();
    });

    btnSaveDraft.addEventListener("click", async function () {
        try {
            const id = await saveDraft();
            if (id) DT02.showToast(`Đã lưu nháp phiếu xuất #${id}!`, "success");
        } catch (_) {}
    });

    btnSubmitApproval.addEventListener("click", async function () {
        try {
            const id = await saveDraft();
            if (!id) return;
            await DT02.post(`/api/phieu-kho/phieu-xuat/${id}/gui-duyet`);
            DT02.showToast(`Đã gửi duyệt phiếu xuất #${id} tới Quản lý kho!`, "success");
            currentMaPhieuXuat = null;
            if (docCodeInput) docCodeInput.value = "(Tự sinh khi lưu)";
            tbody.innerHTML = "";
            if (getStockForCurrentKho().length > 0) addRow();
        } catch (_) {}
    });

    try {
        const [me, tonKho, nccList] = await Promise.all([
            DT02.me(),
            DT02.get("/api/bao-cao/ton-kho"),
            DT02.get("/api/danh-muc/nha-cung-cap")
        ]);
        stockByWarehouse = tonKho || [];
        const warehouses = me.warehouses || [];
        if (warehouses.length > 0) {
            warehouseSelect.innerHTML = warehouses.map(w =>
                `<option value="${DT02.esc(w.MaKho)}">${DT02.esc(w.MaKho)} – ${DT02.esc(w.TenKho)}</option>`
            ).join("");
        }
        if (nccList && nccList.length > 0) {
            supplierSelect.innerHTML =
                `<option value="">— Không áp dụng —</option>` +
                nccList.map(n => `<option value="${DT02.esc(n.maNCC)}">${DT02.esc(n.maNCC)} – ${DT02.esc(n.tenNCC)}</option>`).join("");
        }
        tbody.innerHTML = "";
        if (getStockForCurrentKho().length > 0) addRow();
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="5" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
    }
});
