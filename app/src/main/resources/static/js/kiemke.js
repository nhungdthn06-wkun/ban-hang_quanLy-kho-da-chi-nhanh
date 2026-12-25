document.addEventListener("DOMContentLoaded", async function () {
    const warehouseSelect = document.getElementById("auditWarehouse");
    const dateInput = document.getElementById("auditDate");
    const tbody = document.querySelector("#auditItemsTable tbody");
    const btnSaveDraft = document.getElementById("btnSaveDraft");
    const btnSubmitApproval = document.getElementById("btnSubmitApproval");

    if (dateInput) dateInput.value = new Date().toISOString().slice(0, 10);

    let currentMaPhieuKK = null;

    function bindDiffInputs() {
        tbody.querySelectorAll(".actual-qty-input").forEach(input => {
            input.addEventListener("input", function () {
                const row = this.closest("tr");
                const systemQty = Number(row.dataset.systemQty || 0);
                const actualQty = Number(this.value || 0);
                const diff = actualQty - systemQty;
                const diffCell = row.querySelector(".diff-cell");
                diffCell.classList.remove("text-red", "text-green", "text-muted");
                if (diff < 0) { diffCell.textContent = String(diff); diffCell.classList.add("text-red"); }
                else if (diff > 0) { diffCell.textContent = `+${diff}`; diffCell.classList.add("text-green"); }
                else { diffCell.textContent = "0"; diffCell.classList.add("text-muted"); }
            });
        });
    }

    async function loadStockForWarehouse(maKho) {
        currentMaPhieuKK = null;
        try {
            const list = await DT02.get(`/api/bao-cao/ton-kho?maKho=${encodeURIComponent(maKho)}`);
            if (!list || list.length === 0) {
                tbody.innerHTML = `<tr><td colspan="5" style="text-align:center; color:#64748b; padding:18px;">Kho ${DT02.esc(maKho)} chưa có dữ liệu tồn để kiểm kê.</td></tr>`;
                return;
            }
            tbody.innerHTML = list.map(r => `
                <tr data-masp="${DT02.esc(r.MaSP)}" data-system-qty="${r.SoLuongTon}">
                    <td class="fw-medium">${DT02.esc(r.MaSP)}</td>
                    <td>${DT02.esc(r.TenSP)}</td>
                    <td class="text-right">${DT02.formatNumber(r.SoLuongTon)}</td>
                    <td class="text-right">
                        <input type="number" class="qty-table-input actual-qty-input" min="0" step="1" value="${r.SoLuongTon}">
                    </td>
                    <td class="text-right diff-cell text-muted">0</td>
                </tr>
            `).join("");
            bindDiffInputs();
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="5" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    async function saveDraftAudit() {
        const maKho = warehouseSelect.value;
        const rows = [];
        tbody.querySelectorAll("tr[data-masp]").forEach(tr => {
            const sl = Number(tr.querySelector(".actual-qty-input")?.value || 0);
            rows.push({ MaSP: tr.dataset.masp, SoLuongThucTe: sl });
        });
        if (rows.length === 0) {
            DT02.showToast("Không có sản phẩm để lưu kiểm kê.", "error");
            return null;
        }
        if (!currentMaPhieuKK) {
            const created = await DT02.post("/api/kiem-ke", { maKho });
            currentMaPhieuKK = created.maPhieuKK;
        }
        await DT02.post(`/api/kiem-ke/${currentMaPhieuKK}/chi-tiet`, {
            chiTietJson: JSON.stringify(rows)
        });
        return currentMaPhieuKK;
    }

    warehouseSelect.addEventListener("change", () => loadStockForWarehouse(warehouseSelect.value));

    btnSaveDraft.addEventListener("click", async () => {
        try {
            const id = await saveDraftAudit();
            if (id) DT02.showToast(`Đã lưu số kiểm kê thực tế cho phiếu KK #${id}!`, "success");
        } catch (_) {}
    });

    btnSubmitApproval.addEventListener("click", async () => {
        try {
            const id = await saveDraftAudit();
            if (!id) return;
            await DT02.post(`/api/kiem-ke/${id}/gui-duyet`);
            DT02.showToast(`Đã gửi duyệt phiếu kiểm kê #${id} tới Quản lý kho!`, "success");
            await loadStockForWarehouse(warehouseSelect.value);
        } catch (_) {}
    });

    try {
        const me = await DT02.me();
        const warehouses = me.warehouses || [];
        if (warehouses.length > 0) {
            warehouseSelect.innerHTML = warehouses.map(w =>
                `<option value="${DT02.esc(w.MaKho)}">${DT02.esc(w.MaKho)} – ${DT02.esc(w.TenKho)}</option>`
            ).join("");
            await loadStockForWarehouse(warehouses[0].MaKho);
        }
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="5" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
    }
});
