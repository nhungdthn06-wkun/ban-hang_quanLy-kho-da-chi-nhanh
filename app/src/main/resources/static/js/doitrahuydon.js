document.addEventListener("DOMContentLoaded", function () {
    const createForm = document.getElementById("createReturnForm");
    const invoiceSelect = document.getElementById("originalInvoiceSelect");
    const typeSelect = document.getElementById("requestTypeSelect");
    const reasonInput = document.getElementById("requestReasonInput");
    const myRequestTableBody = document.querySelector("#myRequestTable tbody");

    let nextReqNumber = 6;

    createForm.addEventListener("submit", function (e) {
        e.preventDefault();

        const invoiceCode = invoiceSelect.value;
        const reqType = typeSelect.value;
        const reqCode = `YC-000${nextReqNumber}`;
        nextReqNumber += 1;

        const newRow = document.createElement("tr");
        newRow.innerHTML = `
            <td class="fw-medium">${reqCode}</td>
            <td>${reqType}</td>
            <td>${invoiceCode}</td>
            <td><span class="badge badge-warning">Chờ duyệt</span></td>
        `;

        myRequestTableBody.prepend(newRow);
        reasonInput.value = "";
        alert(`Đã gửi yêu cầu ${reqCode} (${reqType} cho hóa đơn ${invoiceCode}) tới Quản lý chi nhánh!`);
    });
});