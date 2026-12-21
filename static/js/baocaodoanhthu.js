document.addEventListener("DOMContentLoaded", function () {
    const filterSelect = document.getElementById("branchReportWarehouseFilter");
    const revenueEl = document.getElementById("kpiBranchRevenue");
    const subEl = document.getElementById("kpiBranchSub");
    const ordersEl = document.getElementById("kpiBranchOrders");
    const avgEl = document.getElementById("kpiBranchAvg");
    const rows = document.querySelectorAll("#branchWarehousesRevenueTable tbody tr");

    const statsByKho = {
        all: { rev: "930,4 tr", sub: "Chi nhánh Hà Nội", orders: "2.140", avg: "434.700" },
        KHO01: { rev: "576,8 tr", sub: "KHO01 – Kho Hà Nội 1", orders: "1.320", avg: "436.900" },
        KHO02: { rev: "353,6 tr", sub: "KHO02 – Kho Hà Nội 2", orders: "820", avg: "431.200" }
    };

    filterSelect.addEventListener("change", function () {
        const val = this.value;
        const data = statsByKho[val] || statsByKho.all;

        revenueEl.innerHTML = `${data.rev} <u>đ</u>`;
        subEl.textContent = data.sub;
        ordersEl.textContent = data.orders;
        avgEl.innerHTML = `${data.avg} <u>đ</u>`;

        rows.forEach(row => {
            row.style.display = (val === "all" || row.getAttribute("data-kho") === val) ? "" : "none";
        });
    });

    document.getElementById("btnExportBranchReport").addEventListener("click", function () {
        alert("Đang xuất báo cáo doanh thu Chi nhánh Hà Nội ra file Excel (.xlsx)...");
    });
});