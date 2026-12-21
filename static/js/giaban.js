document.addEventListener("DOMContentLoaded", function () {
    const historyData = {
        "SKU0012": [
            { from: "01/12/2026", to: "—", price: 890000, user: "Admin hệ thống" },
            { from: "01/10/2026", to: "30/11/2026", price: 920000, user: "Admin hệ thống" }
        ],
        "SKU0047": [
            { from: "15/11/2026", to: "—", price: 420000, user: "Admin hệ thống" },
            { from: "01/09/2026", to: "14/11/2026", price: 450000, user: "Admin hệ thống" }
        ]
    };

    const currentRows = document.querySelectorAll("#currentPriceTable tbody tr");
    const historyTitle = document.getElementById("priceHistoryTitle");
    const historyTbody = document.querySelector("#priceHistoryTable tbody");
    const productSelect = document.getElementById("priceProductSelect");
    const newPriceInput = document.getElementById("newPriceInput");
    const effectiveDateInput = document.getElementById("effectiveDateInput");
    const btnSaveNewPrice = document.getElementById("btnSaveNewPrice");

    function renderHistory(sku) {
        historyTitle.textContent = `Lịch sử giá – ${sku}`;
        const list = historyData[sku] || [];
        historyTbody.innerHTML = list.map(item => `
            <tr>
                <td>${item.from}</td>
                <td>${item.to}</td>
                <td class="text-right">${item.price.toLocaleString("vi-VN")} <u>đ</u></td>
                <td style="padding-left: 12px;">${item.user}</td>
            </tr>
        `).join("");
    }

    currentRows.forEach(row => {
        row.addEventListener("click", function () {
            currentRows.forEach(r => r.classList.remove("selected-row"));
            this.classList.add("selected-row");
            const sku = this.getAttribute("data-sku");
            productSelect.value = sku;
            renderHistory(sku);
        });
    });

    productSelect.addEventListener("change", function () {
        const sku = this.value;
        currentRows.forEach(r => {
            r.classList.toggle("selected-row", r.getAttribute("data-sku") === sku);
        });
        renderHistory(sku);
    });

    btnSaveNewPrice.addEventListener("click", function () {
        const sku = productSelect.value;
        const priceVal = parseInt(newPriceInput.value, 10);
        if (!priceVal || priceVal <= 0) {
            alert("Vui lòng nhập giá bán mới hợp lệ!");
            return;
        }

        const rawDate = effectiveDateInput.value;
        const formattedDate = rawDate ? rawDate.split("-").reverse().join("/") : "12/07/2026";

        if (historyData[sku] && historyData[sku].length > 0) {
            historyData[sku][0].to = formattedDate;
        }
        historyData[sku].unshift({
            from: formattedDate,
            to: "—",
            price: priceVal,
            user: "Admin hệ thống"
        });

        // Cập nhật bảng Giá hiện hành
        const targetRow = document.querySelector(`#currentPriceTable tbody tr[data-sku="${sku}"]`);
        if (targetRow) {
            targetRow.cells[2].innerHTML = `${priceVal.toLocaleString("vi-VN")} <u>đ</u>`;
            targetRow.cells[3].textContent = formattedDate;
        }

        renderHistory(sku);
        newPriceInput.value = "";
        alert(`Đã lưu giá mới ${priceVal.toLocaleString("vi-VN")} đ cho ${sku}!`);
    });
});