document.addEventListener("DOMContentLoaded", function () {
    const searchInput = document.getElementById("customerSearchInput");
    const tableBody = document.querySelector("#customerTable tbody");
    const modal = document.getElementById("customerModal");
    const modalTitle = document.getElementById("customerModalTitle");
    const customerForm = document.getElementById("customerForm");

    const nameInput = document.getElementById("custNameInput");
    const phoneInput = document.getElementById("custPhoneInput");
    const emailInput = document.getElementById("custEmailInput");
    const statusSelect = document.getElementById("custStatusSelect");

    let editingRow = null;
    let nextCustNum = 5;

    // Tìm kiếm theo tên hoặc số điện thoại
    searchInput.addEventListener("input", function () {
        const keyword = searchInput.value.trim().toLowerCase();
        const rows = tableBody.querySelectorAll("tr");
        rows.forEach(row => {
            const name = row.cells[1].textContent.toLowerCase();
            const phone = row.cells[2].textContent.toLowerCase();
            row.style.display = (name.includes(keyword) || phone.includes(keyword)) ? "" : "none";
        });
    });

    function openModal(row = null) {
        editingRow = row;
        if (row) {
            modalTitle.textContent = `Sửa thông tin ${row.cells[0].textContent}`;
            nameInput.value = row.cells[1].textContent;
            phoneInput.value = row.cells[2].textContent;
            const emailVal = row.cells[3].textContent.trim();
            emailInput.value = emailVal === "—" ? "" : emailVal;
            statusSelect.value = row.cells[4].textContent.trim();
        } else {
            modalTitle.textContent = "Thêm khách hàng";
            customerForm.reset();
            statusSelect.value = "Hoạt động";
        }
        modal.classList.add("open");
    }

    function closeModal() {
        modal.classList.remove("open");
        editingRow = null;
    }

    document.getElementById("btnOpenAddCustomer").addEventListener("click", () => openModal(null));
    document.getElementById("btnCloseCustomerModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelCustomerModal").addEventListener("click", closeModal);

    // Bấm nút "Sửa" trên từng dòng
    tableBody.addEventListener("click", function (e) {
        if (e.target.classList.contains("btn-edit-customer")) {
            const row = e.target.closest("tr");
            openModal(row);
        }
    });

    // Lưu thêm mới hoặc cập nhật
    customerForm.addEventListener("submit", function (e) {
        e.preventDefault();
        const name = nameInput.value.trim();
        const phone = phoneInput.value.trim();
        const email = emailInput.value.trim() || "—";
        const status = statusSelect.value;
        const badgeHtml = status === "Hoạt động"
            ? `<span class="badge badge-success">Hoạt động</span>`
            : `<span class="badge badge-danger">Đã khóa</span>`;

        if (editingRow) {
            editingRow.cells[1].textContent = name;
            editingRow.cells[2].textContent = phone;
            editingRow.cells[3].textContent = email;
            editingRow.cells[4].innerHTML = badgeHtml;
        } else {
            const newCode = `KH000${nextCustNum}`;
            nextCustNum += 1;
            const newRow = document.createElement("tr");
            newRow.innerHTML = `
                <td class="fw-medium">${newCode}</td>
                <td>${name}</td>
                <td>${phone}</td>
                <td>${email}</td>
                <td>${badgeHtml}</td>
                <td class="text-right"><a href="javascript:void(0)" class="link-action btn-edit-customer">Sửa</a></td>
            `;
            tableBody.appendChild(newRow);
        }
        closeModal();
    });
});