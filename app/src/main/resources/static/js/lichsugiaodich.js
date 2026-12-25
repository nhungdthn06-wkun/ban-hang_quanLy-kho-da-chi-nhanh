document.addEventListener("DOMContentLoaded", function () {
    const warehouseFilter = document.getElementById("txWarehouseFilter");
    const typeFilter = document.getElementById("txTypeFilter");
    const tableRows = document.querySelectorAll("#stockTxTable tbody tr");

    function filterTransactions() {
        const selectedKho = warehouseFilter.value;
        const selectedType = typeFilter.value;

        tableRows.forEach(row => {
            const kho = row.cells[2].textContent.trim();
            const type = row.cells[3].textContent.trim();

            const matchKho = selectedKho === "all" || kho === selectedKho;
            const matchType = selectedType === "all" || type === selectedType;
            row.style.display = (matchKho && matchType) ? "" : "none";
        });
    }

    warehouseFilter.addEventListener("change", filterTransactions);
    typeFilter.addEventListener("change", filterTransactions);
});