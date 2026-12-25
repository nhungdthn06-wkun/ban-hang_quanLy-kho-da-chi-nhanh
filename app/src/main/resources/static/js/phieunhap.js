document.addEventListener("DOMContentLoaded", function () {
    const tableBody = document.querySelector("#importItemsTable tbody");
    const totalQtyEl = document.getElementById("importTotalQty");
    const totalAmountEl = document.getElementById("importTotalAmount");
    const btnAddRow = document.getElementById("btnAddImportRow");

    function updateSummary() {
        let sumQty = 0;
        let sumMoney = 0;

        tableBody.querySelectorAll("tr").forEach(row => {
            const qty = parseInt(row.getAttribute("data-qty"), 10) || 0;
            const price = parseInt(row.getAttribute("data-price"), 10) || 0;
            sumQty += qty;
            sumMoney += qty * price;
        });

        totalQtyEl.textContent = sumQty.toLocaleString("vi-VN");
        totalAmountEl.innerHTML = `${sumMoney.toLocaleString("vi-VN")} <u>đ</u>`;
    }

    btnAddRow.addEventListener("click", function () {
        const qty = 30;
        const price = 105000;
        const amount = qty * price;

        const newRow = document.createElement("tr");
        newRow.setAttribute("data-qty", qty);
        newRow.setAttribute("data-price", price);
        newRow.innerHTML = `
            <td class="fw-medium">SKU0106</td>
            <td>Ốp lưng điện thoại</td>
            <td>Phụ kiện</td>
            <td>Cái</td>
            <td class="text-right">${qty}</td>
            <td class="text-right">${price.toLocaleString("vi-VN")}</td>
            <td class="text-right fw-medium">${amount.toLocaleString("vi-VN")}</td>
        `;
        tableBody.appendChild(newRow);
        updateSummary();
    });
});