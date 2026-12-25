document.addEventListener("DOMContentLoaded", function () {
    const warehouseSelect = document.getElementById("warehouseFilterSelect");
    const searchInput = document.getElementById("inventorySearchInput");
    const tableRows = document.querySelectorAll("#inventoryTable tbody tr");

    function updateInventoryView() {
        const selectedKho = warehouseSelect.value;
        const keyword = searchInput.value.trim().toLowerCase();

        tableRows.forEach(row => {
            const sku = row.cells[0].textContent.toLowerCase();
            const name = row.cells[1].textContent.toLowerCase();
            const category = row.cells[2].textContent.toLowerCase();

            // Cập nhật số lượng theo kho chọn
            const qtyAttr = selectedKho === "KHO01" ? "data-qty-kho01" : "data-qty-kho02";
            const qty = parseInt(row.getAttribute(qtyAttr), 10) || 0;
            row.cells[3].textContent = qty;

            if (qty < 10) {
                row.cells[4].innerHTML = `<span class="badge badge-danger">Sắp hết</span>`;
            } else {
                row.cells[4].innerHTML = `<span class="badge badge-success">Còn hàng</span>`;
            }

            // Lọc tìm kiếm
            const match = sku.includes(keyword) || name.includes(keyword) || category.includes(keyword);
            row.style.display = match ? "" : "none";
        });
    }

    warehouseSelect.addEventListener("change", updateInventoryView);
    searchInput.addEventListener("input", updateInventoryView);
});