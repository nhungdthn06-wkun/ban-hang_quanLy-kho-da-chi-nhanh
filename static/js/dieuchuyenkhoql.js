document.addEventListener("DOMContentLoaded", function () {
    const tabs = document.querySelectorAll("#transferTabs .filter-tab");
    const tableBody = document.querySelector("#transfersTable tbody");

    tabs.forEach(tab => {
        tab.addEventListener("click", function () {
            tabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");

            const status = this.getAttribute("data-status");
            tableBody.querySelectorAll("tr").forEach(row => {
                const rowStatus = row.getAttribute("data-status");
                row.style.display = (status === "all" || rowStatus === status) ? "" : "none";
            });
        });
    });

    tableBody.addEventListener("click", function (e) {
        if (e.target.classList.contains("btn-approve-export")) {
            const row = e.target.closest("tr");
            const code = row.cells[0].textContent.trim();

            row.setAttribute("data-status", "Đang vận chuyển");
            row.cells[4].innerHTML = `<span class="badge badge-warning">Đang vận chuyển</span>`;
            row.cells[5].className = "text-muted";
            row.cells[5].style.fontSize = "13px";
            row.cells[5].textContent = "Chờ kho nhận xác nhận";

            alert(`Đã duyệt xuất phiếu điều chuyển ${code}! Trạng thái chuyển sang Đang vận chuyển.`);
        }
    });
});