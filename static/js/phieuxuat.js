document.addEventListener("DOMContentLoaded", function () {
    const tableBody = document.querySelector("#exportItemsTable tbody");
    const btnAddRow = document.getElementById("btnAddExportRow");

    btnAddRow.addEventListener("click", function () {
        const newRow = document.createElement("tr");
        newRow.innerHTML = `
            <td class="fw-medium">SKU0012</td>
            <td>Tai nghe không dây</td>
            <td class="text-right">5</td>
            <td class="text-right">
                <input type="number" class="qty-table-input" min="1" max="5" value="1">
            </td>
            <td style="padding-left: 16px;">
                <input type="text" class="qty-table-input" style="width: 170px;" placeholder="Nhập lý do...">
            </td>
        `;
        tableBody.appendChild(newRow);
    });
});