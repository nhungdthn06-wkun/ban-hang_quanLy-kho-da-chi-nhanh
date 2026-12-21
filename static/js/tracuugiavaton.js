document.addEventListener("DOMContentLoaded", function () {
    const searchInput = document.getElementById("stockPriceSearchInput");
    const tableRows = document.querySelectorAll("#stockPriceTable tbody tr");

    searchInput.addEventListener("input", function () {
        const keyword = searchInput.value.trim().toLowerCase();

        tableRows.forEach(row => {
            const sku = row.cells[0].textContent.toLowerCase();
            const productName = row.cells[1].textContent.toLowerCase();
            const category = row.cells[2].textContent.toLowerCase();

            const isMatch = sku.includes(keyword) || productName.includes(keyword) || category.includes(keyword);
            row.style.display = isMatch ? "" : "none";
        });
    });
});