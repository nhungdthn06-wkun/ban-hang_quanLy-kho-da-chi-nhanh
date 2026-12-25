document.addEventListener("DOMContentLoaded", function () {
    const tabs = document.querySelectorAll("#approvalTabs .filter-tab");
    const tableBody = document.querySelector("#warehouseApprovalsTable tbody");
    let currentFilter = "pending";

    function applyFilter() {
        tableBody.querySelectorAll("tr").forEach(row => {
            const rowType = row.getAttribute("data-type");
            const rowStatus = row.getAttribute("data-status");

            if (currentFilter === "pending") {
                row.style.display = rowStatus === "pending" ? "" : "none";
            } else {
                row.style.display = rowType === currentFilter ? "" : "none";
            }
        });
    }

    tabs.forEach(tab => {
        tab.addEventListener("click", function () {
            tabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");
            currentFilter = this.getAttribute("data-filter");
            applyFilter();
        });
    });

    tableBody.addEventListener("click", function (e) {
        const row = e.target.closest("tr");
        if (!row) return;
        const docCode = row.cells[0].textContent.trim();

        if (e.target.classList.contains("btn-approve-voucher")) {
            row.setAttribute("data-status", "approved");
            row.cells[4].innerHTML = `<span class="badge badge-success">Đã duyệt</span>`;
            row.cells[5].innerHTML = `<span class="text-muted" style="font-size: 12.5px;">Đã xử lý</span>`;
            alert(`Đã duyệt chứng từ ${docCode}!`);
        } else if (e.target.classList.contains("btn-reject-voucher")) {
            row.setAttribute("data-status", "rejected");
            row.cells[4].innerHTML = `<span class="badge badge-danger">Từ chối</span>`;
            row.cells[5].innerHTML = `<span class="text-muted" style="font-size: 12.5px;">Đã xử lý</span>`;
            alert(`Đã từ chối chứng từ ${docCode}.`);
        }
    });
});