document.addEventListener("DOMContentLoaded", function () {
    const filterTabs = document.querySelectorAll("#invoiceFilterTabs .filter-tab");
    const searchInput = document.getElementById("invoiceSearchInput");
    const tableRows = document.querySelectorAll("#invoiceTable tbody tr");

    let currentStatus = "all";

    function filterInvoices() {
        const keyword = searchInput.value.trim().toLowerCase();

        tableRows.forEach(row => {
            const rowStatus = row.getAttribute("data-status");
            const invoiceCode = row.cells[0].textContent.toLowerCase();
            const customerName = row.cells[2].textContent.toLowerCase();

            const matchesStatus = (currentStatus === "all") || (rowStatus === currentStatus);
            const matchesKeyword = invoiceCode.includes(keyword) || customerName.includes(keyword);

            row.style.display = (matchesStatus && matchesKeyword) ? "" : "none";
        });
    }

    filterTabs.forEach(tab => {
        tab.addEventListener("click", function () {
            filterTabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");

            currentStatus = this.getAttribute("data-status");
            filterInvoices();
        });
    });

    searchInput.addEventListener("input", filterInvoices);
});