document.addEventListener("DOMContentLoaded", function () {
    const searchInput = document.getElementById("supplierSearchInput");
    const tableBody = document.querySelector("#suppliersTable tbody");

    const modal = document.getElementById("supplierModal");
    const modalTitle = document.getElementById("supplierModalTitle");
    const supplierForm = document.getElementById("supplierForm");
    const nameInput = document.getElementById("supNameInput");
    const phoneInput = document.getElementById("supPhoneInput");
    const addressInput = document.getElementById("supAddressInput");
    const statusSelect = document.getElementById("supStatusSelect");

    let editingRow = null;
    let nextSupNum = 4;

    searchInput.addEventListener("input", function () {
        const keyword = this.value.trim().toLowerCase();
        tableBody.querySelectorAll("tr").forEach(row => {
            const code = row.cells[0].textContent.toLowerCase();
            const name = row.cells[1].textContent.toLowerCase();
            row.style.display = (code.includes(keyword) || name.includes(keyword)) ? "" : "none";
        });
    });

    function openModal(row = null) {
        editingRow = row;
        if (row) {
            modalTitle.textContent = `Sửa nhà cung cấp ${row.cells[0].textContent}`;
            nameInput.value = row.cells[1].textContent;
            phoneInput.value = row.cells[2].textContent;
            addressInput.value = row.cells[3].textContent;
            statusSelect.value = row.cells[4].textContent.trim();
        } else {
            modalTitle.textContent = "Thêm nhà cung cấp";
            supplierForm.reset();
        }
        modal.classList.add("open");
    }

    function closeModal() {
        modal.classList.remove("open");
        editingRow = null;
    }

    document.getElementById("btnOpenAddSupplier").addEventListener("click", () => openModal(null));
    document.getElementById("btnCloseSupplierModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelSupplierModal").addEventListener("click", closeModal);

    tableBody.addEventListener("click", function (e) {
        if (e.target.classList.contains("btn-edit-supplier")) {
            openModal(e.target.closest("tr"));
        }
    });

    supplierForm.addEventListener("submit", function (e) {
        e.preventDefault();
        const badgeHtml = statusSelect.value === "Hoạt động"
            ? `<span class="badge badge-success">Hoạt động</span>`
            : `<span class="badge badge-danger">Đã khóa</span>`;

        if (editingRow) {
            editingRow.cells[1].textContent = nameInput.value.trim();
            editingRow.cells[2].textContent = phoneInput.value.trim();
            editingRow.cells[3].textContent = addressInput.value.trim();
            editingRow.cells[4].innerHTML = badgeHtml;
        } else {
            const code = `NCC0${nextSupNum}`;
            nextSupNum += 1;
            const newRow = document.createElement("tr");
            newRow.innerHTML = `
                <td class="fw-medium">${code}</td>
                <td>${nameInput.value.trim()}</td>
                <td>${phoneInput.value.trim()}</td>
                <td>${addressInput.value.trim()}</td>
                <td>${badgeHtml}</td>
                <td class="text-right">
                    <a href="javascript:void(0)" class="link-action btn-edit-supplier">Sửa</a>
                </td>
            `;
            tableBody.appendChild(newRow);
        }
        closeModal();
    });
});
// ================= NÚT THAO TÁC NHÀ CUNG CẤP (SỬA / KHÓA / MỞ KHÓA) =================
(function initSupplierActionButtons() {
    const LOCKED_SUPPLIERS_KEY = "bhk_locked_suppliers_v1";
    const EDITED_SUPPLIERS_KEY = "bhk_edited_suppliers_v1";

    // Xác định đúng bảng Nhà cung cấp (cột đầu tiên là "Mã NCC")
    const firstHeader = document.querySelector(".data-table thead th")?.textContent.trim();
    const tableBody = document.querySelector(".data-table tbody");
    if (!tableBody || firstHeader !== "Mã NCC") return;

    // 1. Chèn CSS nút bấm bo góc (tương thích cả Light & Dark mode)
    if (!document.getElementById("supplierActionBtnStyles")) {
        const style = document.createElement("style");
        style.id = "supplierActionBtnStyles";
        style.textContent = `
            .tbl-action-group {
                display: inline-flex;
                align-items: center;
                justify-content: flex-end;
                gap: 6px;
                flex-wrap: nowrap;
            }
            .tbl-btn {
                display: inline-flex;
                align-items: center;
                gap: 4px;
                padding: 5px 11px;
                font-size: 12px;
                font-weight: 600;
                border-radius: 6px;
                border: 1px solid transparent;
                cursor: pointer;
                transition: all 0.15s ease;
                white-space: nowrap;
                line-height: 1.2;
            }
            .tbl-btn-edit { background: #f8fafc; color: #334155; border-color: #cbd5e1; }
            .tbl-btn-edit:hover { background: #e2e8f0; color: #0f172a; }
            .tbl-btn-lock { background: #fef2f2; color: #dc2626; border-color: #fecaca; }
            .tbl-btn-lock:hover { background: #fee2e2; }
            .tbl-btn-unlock { background: #f0fdf4; color: #15803d; border-color: #bbf7d0; }
            .tbl-btn-unlock:hover { background: #dcfce7; }
            body.dark-mode .tbl-btn-edit { background: #1e293b; color: #e2e8f0; border-color: #334155; }
            body.dark-mode .tbl-btn-edit:hover { background: #334155; }
            body.dark-mode .tbl-btn-lock { background: rgba(220, 38, 38, 0.18); color: #f87171; border-color: rgba(248, 113, 113, 0.35); }
            body.dark-mode .tbl-btn-unlock { background: rgba(22, 163, 74, 0.18); color: #4ade80; border-color: rgba(74, 222, 128, 0.35); }
        `;
        document.head.appendChild(style);
    }

    // 2. Tạo Modal Sửa thông tin Nhà cung cấp
    let editModal = document.getElementById("adminEditSupplierModal");
    if (!editModal) {
        editModal = document.createElement("div");
        editModal.id = "adminEditSupplierModal";
        editModal.className = "modal-backdrop";
        editModal.innerHTML = `
            <div class="modal-box" style="max-width: 430px; width: 92%;">
                <div class="modal-header" style="display:flex;justify-content:space-between;align-items:center;margin-bottom:14px;">
                    <div class="card-title" style="font-size:16px;">Sửa thông tin nhà cung cấp</div>
                    <button type="button" id="closeEditSupModalBtn" style="font-size:20px;background:none;border:none;cursor:pointer;color:inherit;">&times;</button>
                </div>
                <form id="adminEditSupplierForm">
                    <div style="margin-bottom:12px;">
                        <label style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Mã NCC</label>
                        <input type="text" id="editSupCode" class="form-control" disabled style="opacity:0.75;">
                    </div>
                    <div style="margin-bottom:12px;">
                        <label for="editSupName" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Tên nhà cung cấp</label>
                        <input type="text" id="editSupName" class="form-control" required>
                    </div>
                    <div style="margin-bottom:12px;">
                        <label for="editSupPhone" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Số điện thoại</label>
                        <input type="text" id="editSupPhone" class="form-control" required>
                    </div>
                    <div style="margin-bottom:16px;">
                        <label for="editSupAddress" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Địa chỉ</label>
                        <input type="text" id="editSupAddress" class="form-control" required>
                    </div>
                    <div class="modal-footer" style="display:flex;justify-content:flex-end;gap:8px;">
                        <button type="button" class="btn-outline" id="cancelEditSupModalBtn">Hủy</button>
                        <button type="submit" class="btn-primary">Lưu thay đổi</button>
                    </div>
                </form>
            </div>
        `;
        document.body.appendChild(editModal);
    }

    const getLockedMap = () => {
        try { return JSON.parse(localStorage.getItem(LOCKED_SUPPLIERS_KEY) || '{"NCC03": true}'); } catch (e) { return { NCC03: true }; }
    };
    const getEditedMap = () => {
        try { return JSON.parse(localStorage.getItem(EDITED_SUPPLIERS_KEY) || "{}"); } catch (e) { return {}; }
    };

    let editingRow = null;
    let editingCode = "";

    const closeEditModal = () => editModal.classList.remove("open");
    document.getElementById("closeEditSupModalBtn").addEventListener("click", closeEditModal);
    document.getElementById("cancelEditSupModalBtn").addEventListener("click", closeEditModal);
    editModal.addEventListener("click", e => { if (e.target === editModal) closeEditModal(); });

    document.getElementById("adminEditSupplierForm").addEventListener("submit", function (e) {
        e.preventDefault();
        if (!editingRow) return;

        const newName = document.getElementById("editSupName").value.trim();
        const newPhone = document.getElementById("editSupPhone").value.trim();
        const newAddr = document.getElementById("editSupAddress").value.trim();

        const cells = editingRow.querySelectorAll("td");
        cells[1].textContent = newName;
        cells[2].textContent = newPhone;
        cells[3].textContent = newAddr;

        const edited = getEditedMap();
        edited[editingCode] = { name: newName, phone: newPhone, address: newAddr };
        localStorage.setItem(EDITED_SUPPLIERS_KEY, JSON.stringify(edited));

        closeEditModal();
    });

    // 3. Render lại cột trạng thái & nút bấm đóng khung cho từng dòng
    function enhanceSupplierRows() {
        const lockedMap = getLockedMap();
        const editedMap = getEditedMap();
        const rows = Array.from(tableBody.querySelectorAll("tr"));

        rows.forEach(row => {
            const cells = row.querySelectorAll("td");
            if (cells.length < 6) return;

            const code = cells[0].textContent.trim().toUpperCase();
            if (editedMap[code]) {
                cells[1].textContent = editedMap[code].name;
                cells[2].textContent = editedMap[code].phone;
                cells[3].textContent = editedMap[code].address;
            }

            const statusCell = cells[4];
            const actionCell = cells[5];
            const initialLocked = statusCell.textContent.trim().includes("Đã khóa");
            const isLocked = typeof lockedMap[code] === "boolean" ? lockedMap[code] : initialLocked;

            statusCell.innerHTML = isLocked
                ? `<span class="badge-pill" style="background:#fee2e2;color:#b91c1c;">Đã khóa</span>`
                : `<span class="badge-pill" style="background:#dcfce7;color:#15803d;">Hoạt động</span>`;

            actionCell.style.textAlign = "right";
            actionCell.innerHTML = isLocked
                ? `<div class="tbl-action-group">
                       <button type="button" class="tbl-btn tbl-btn-edit" data-act="edit">Sửa</button>
                       <button type="button" class="tbl-btn tbl-btn-unlock" data-act="unlock">Mở khóa</button>
                   </div>`
                : `<div class="tbl-action-group">
                       <button type="button" class="tbl-btn tbl-btn-edit" data-act="edit">Sửa</button>
                       <button type="button" class="tbl-btn tbl-btn-lock" data-act="lock">Khóa</button>
                   </div>`;
        });
    }

    enhanceSupplierRows();
    const observer = new MutationObserver(() => {
        observer.disconnect();
        enhanceSupplierRows();
        observer.observe(tableBody, { childList: true });
    });
    observer.observe(tableBody, { childList: true });

    // 4. Bắt sự kiện bấm nút Sửa / Khóa / Mở khóa
    tableBody.addEventListener("click", function (e) {
        const btn = e.target.closest(".tbl-btn");
        if (!btn) return;

        const act = btn.getAttribute("data-act");
        const row = btn.closest("tr");
        const cells = row.querySelectorAll("td");
        const code = cells[0]?.textContent.trim().toUpperCase() || "";
        const name = cells[1]?.textContent.trim() || "";
        const phone = cells[2]?.textContent.trim() || "";
        const address = cells[3]?.textContent.trim() || "";

        if (act === "edit") {
            e.preventDefault();
            e.stopImmediatePropagation();
            editingRow = row;
            editingCode = code;
            document.getElementById("editSupCode").value = code;
            document.getElementById("editSupName").value = name;
            document.getElementById("editSupPhone").value = phone;
            document.getElementById("editSupAddress").value = address;
            editModal.classList.add("open");
        } else if (act === "lock") {
            if (!confirm(`Bạn có chắc muốn KHÓA nhà cung cấp "${name}" (${code}) không?\nNhà cung cấp bị khóa sẽ không hiển thị khi lập phiếu nhập mới.`)) return;
            const map = getLockedMap();
            map[code] = true;
            localStorage.setItem(LOCKED_SUPPLIERS_KEY, JSON.stringify(map));
            enhanceSupplierRows();
        } else if (act === "unlock") {
            const map = getLockedMap();
            map[code] = false;
            localStorage.setItem(LOCKED_SUPPLIERS_KEY, JSON.stringify(map));
            enhanceSupplierRows();
        }
    });

    // 5. Kích hoạt lọc nhanh cho ô "Tìm theo tên" trên trang Nhà cung cấp
    const searchInput = document.querySelector('.main-content input[placeholder*="Tìm"]');
    if (searchInput) {
        searchInput.addEventListener("input", function () {
            const kw = this.value.trim().toLowerCase();
            Array.from(tableBody.querySelectorAll("tr")).forEach(row => {
                row.style.display = !kw || row.textContent.toLowerCase().includes(kw) ? "" : "none";
            });
        });
    }
})();