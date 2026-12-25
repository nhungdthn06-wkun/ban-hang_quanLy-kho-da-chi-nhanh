document.addEventListener("DOMContentLoaded", async function () {
    const warehouseSelect = document.getElementById("warehouseFilterSelect");
    const searchInput = document.getElementById("inventorySearchInput");
    const tbody = document.querySelector("#inventoryTable tbody");

    let allStock = [];

    function render() {
        const selectedKho = warehouseSelect.value;
        const keyword = (searchInput.value || "").trim().toLowerCase();
        const filtered = allStock.filter(r => {
            const matchKho = !selectedKho || selectedKho === "ALL" || r.MaKho === selectedKho;
            const text = `${r.MaSP} ${r.TenSP} ${r.TenDanhMuc || ""}`.toLowerCase();
            return matchKho && (!keyword || text.includes(keyword));
        });

        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="5" style="text-align:center; padding:18px; color:#64748b;">Không có tồn kho phù hợp.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(r => {
            const qty = Number(r.SoLuongTon || 0);
            const badge = qty <= 0
                ? `<span class="badge badge-danger">Hết hàng</span>`
                : (qty <= 10 ? `<span class="badge badge-danger">Sắp hết</span>` : `<span class="badge badge-success">Còn hàng</span>`);
            return `
                <tr>
                    <td class="fw-medium">${DT02.esc(r.MaSP)}</td>
                    <td>${DT02.esc(r.TenSP)}</td>
                    <td>${DT02.esc(r.TenDanhMuc || "—")}</td>
                    <td class="text-right fw-medium">${DT02.formatNumber(qty)}</td>
                    <td style="padding-left: 16px;">${badge}</td>
                </tr>
            `;
        }).join("");
    }

    warehouseSelect.addEventListener("change", render);
    searchInput.addEventListener("input", render);

    try {
        const [me, tonKho] = await Promise.all([DT02.me(), DT02.get("/api/bao-cao/ton-kho")]);
        allStock = tonKho || [];
        const warehouses = me.warehouses || [];
        if (warehouses.length > 0) {
            warehouseSelect.innerHTML =
                `<option value="ALL">Tất cả kho trong phạm vi (${warehouses.length})</option>` +
                warehouses.map(w => `<option value="${DT02.esc(w.MaKho)}">${DT02.esc(w.MaKho)} – ${DT02.esc(w.TenKho)}</option>`).join("");
        }
        render();
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="5" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
    }
});
