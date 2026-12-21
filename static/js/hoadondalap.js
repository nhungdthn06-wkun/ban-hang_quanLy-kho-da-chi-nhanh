document.addEventListener("DOMContentLoaded", function () {
    const filterTabs = document.querySelectorAll("#myInvoiceFilterTabs .filter-tab");
    const tableRows = document.querySelectorAll("#myInvoiceTable tbody tr");

    filterTabs.forEach(tab => {
        tab.addEventListener("click", function () {
            filterTabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");

            const status = this.getAttribute("data-status");
            tableRows.forEach(row => {
                const rowStatus = row.getAttribute("data-status");
                row.style.display = (status === "all" || rowStatus === status) ? "" : "none";
            });
        });
    });

    document.querySelectorAll(".btn-view-invoice").forEach(btn => {
        btn.addEventListener("click", function () {
            const row = this.closest("tr");
            const code = row.cells[0].textContent;
            const customer = row.cells[2].textContent;
            const total = row.cells[3].textContent;
            alert(`Chi tiết hóa đơn ${code}\nKhách hàng: ${customer}\nTổng tiền: ${total}`);
        });
    });
});