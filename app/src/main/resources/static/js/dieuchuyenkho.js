document.addEventListener("DOMContentLoaded", function () {
    const stepTabs = document.querySelectorAll("#transferStepTabs .filter-tab");
    const btnConfirmReceive = document.getElementById("btnConfirmReceive");
    const stepHint = document.getElementById("transferStepHint");
    const tableRows = document.querySelectorAll("#transferItemsTable tbody tr");
    const fromWarehouse = document.getElementById("transferFromWarehouse");
    const toWarehouse = document.getElementById("transferToWarehouse");

    // Kiểm tra kho xuất và kho nhận phải khác nhau
    function validateWarehouses() {
        if (fromWarehouse.value === toWarehouse.value) {
            alert("Kho xuất và kho nhận phải khác nhau!");
        }
    }
    fromWarehouse.addEventListener("change", validateWarehouses);
    toWarehouse.addEventListener("change", validateWarehouses);

    // Chuyển tab bước
    stepTabs.forEach(tab => {
        tab.addEventListener("click", function () {
            stepTabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");
        });
    });

    // Bấm nút Xác nhận nhận hàng
    btnConfirmReceive.addEventListener("click", function () {
        tableRows.forEach(row => {
            const receivedQty = row.cells[3].getAttribute("data-received");
            row.cells[3].textContent = receivedQty;
            row.cells[3].classList.remove("text-muted");
            row.cells[3].classList.add("fw-medium");

            row.cells[4].textContent = "0";
            row.cells[4].classList.remove("text-muted");
        });

        stepTabs.forEach(t => t.classList.remove("active"));
        const completedTab = document.querySelector('#transferStepTabs .filter-tab[data-step="completed"]');
        if (completedTab) completedTab.classList.add("active");

        stepHint.textContent = "Bước hiện tại: Hoàn tất. Kho nhận đã xác nhận đủ số lượng thực nhận.";
        btnConfirmReceive.style.display = "none";
        alert("Đã xác nhận nhận hàng thành công cho phiếu DC-0008!");
    });
});