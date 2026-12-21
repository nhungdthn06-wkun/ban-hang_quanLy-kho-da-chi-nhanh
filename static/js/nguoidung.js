document.addEventListener("DOMContentLoaded", function () {
    const searchInput = document.getElementById("userSearchInput");
    const roleFilter = document.getElementById("userRoleFilter");
    const tableBody = document.querySelector("#usersTable tbody");

    const modal = document.getElementById("userModal");
    const modalTitle = document.getElementById("userModalTitle");
    const userForm = document.getElementById("userForm");
    const nameInput = document.getElementById("userNameInput");
    const roleSelect = document.getElementById("userRoleSelect");
    const unitInput = document.getElementById("userUnitInput");
    const loginInput = document.getElementById("userLoginInput");

    let editingRow = null;
    let nextEmpNum = 6;

    function filterUsers() {
        const keyword = searchInput.value.trim().toLowerCase();
        const selectedRole = roleFilter.value;

        tableBody.querySelectorAll("tr").forEach(row => {
            const name = row.cells[1].textContent.toLowerCase();
            const role = row.cells[2].textContent.trim();
            const username = row.cells[4].textContent.toLowerCase();

            const matchText = name.includes(keyword) || username.includes(keyword);
            const matchRole = selectedRole === "all" || role === selectedRole;
            row.style.display = (matchText && matchRole) ? "" : "none";
        });
    }

    searchInput.addEventListener("input", filterUsers);
    roleFilter.addEventListener("change", filterUsers);

    function openModal(row = null) {
        editingRow = row;
        if (row) {
            modalTitle.textContent = `Sửa người dùng ${row.cells[0].textContent}`;
            nameInput.value = row.cells[1].textContent;
            roleSelect.value = row.cells[2].textContent.trim();
            unitInput.value = row.cells[3].textContent;
            loginInput.value = row.cells[4].textContent;
        } else {
            modalTitle.textContent = "Thêm người dùng";
            userForm.reset();
        }
        modal.classList.add("open");
    }

    function closeModal() {
        modal.classList.remove("open");
        editingRow = null;
    }

    document.getElementById("btnOpenAddUser").addEventListener("click", () => openModal(null));
    document.getElementById("btnCloseUserModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelUserModal").addEventListener("click", closeModal);

    tableBody.addEventListener("click", function (e) {
        const row = e.target.closest("tr");
        if (!row) return;

        if (e.target.classList.contains("btn-edit-user")) {
            openModal(row);
        } else if (e.target.classList.contains("btn-reset-pw")) {
            alert(`Đã đặt lại mật khẩu mặc định cho tài khoản ${row.cells[4].textContent} (${row.cells[1].textContent})!`);
        } else if (e.target.classList.contains("btn-unlock-user")) {
            row.cells[5].innerHTML = `<span class="badge badge-success">Hoạt động</span>`;
            row.cells[6].innerHTML = `
                <a href="javascript:void(0)" class="link-action btn-edit-user">Sửa</a> ·
                <a href="javascript:void(0)" class="link-action btn-reset-pw">Đặt lại MK</a>
            `;
        }
    });

    userForm.addEventListener("submit", function (e) {
        e.preventDefault();
        if (editingRow) {
            editingRow.cells[1].textContent = nameInput.value.trim();
            editingRow.cells[2].textContent = roleSelect.value;
            editingRow.cells[3].textContent = unitInput.value.trim();
            editingRow.cells[4].textContent = loginInput.value.trim();
        } else {
            const code = `NV00${nextEmpNum}`;
            nextEmpNum += 1;
            const newRow = document.createElement("tr");
            newRow.innerHTML = `
                <td class="fw-medium">${code}</td>
                <td>${nameInput.value.trim()}</td>
                <td>${roleSelect.value}</td>
                <td>${unitInput.value.trim()}</td>
                <td>${loginInput.value.trim()}</td>
                <td><span class="badge badge-success">Hoạt động</span></td>
                <td class="text-right">
                    <a href="javascript:void(0)" class="link-action btn-edit-user">Sửa</a> ·
                    <a href="javascript:void(0)" class="link-action btn-reset-pw">Đặt lại MK</a>
                </td>
            `;
            tableBody.appendChild(newRow);
        }
        closeModal();
    });
});
// ================= TÌM KIẾM NGƯỜI DÙNG (GÕ LỌC NGAY + ENTER + THÔNG BÁO) =================
(function initUserSearchFilter() {
    // Tự động tìm ô input tìm kiếm trên trang nguoidung.html
    const searchInput =
        document.getElementById("userSearchInput") ||
        document.getElementById("searchUserInput") ||
        document.querySelector('.main-content input[placeholder*="Tìm"], .main-content input[type="search"]');

    const tableBody = document.querySelector(".data-table tbody");
    if (!searchInput || !tableBody) return;

    // Hàm bỏ dấu tiếng Việt để tìm "nguyen van a" vẫn khớp "Nguyễn Văn A"
    function removeVietnameseTones(str) {
        return str
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/đ/g, "d")
            .replace(/Đ/g, "D")
            .toLowerCase();
    }

    // Tạo dòng thông báo khi không tìm thấy kết quả
    let emptyRow = document.getElementById("userSearchEmptyRow");
    if (!emptyRow) {
        const colCount = document.querySelectorAll(".data-table thead th").length || 7;
        emptyRow = document.createElement("tr");
        emptyRow.id = "userSearchEmptyRow";
        emptyRow.style.display = "none";
        emptyRow.innerHTML = `
            <td colspan="${colCount}" style="text-align: center; padding: 24px; color: #64748b;">
                <div id="userSearchEmptyText" style="margin-bottom: 8px; font-size: 13.5px;"></div>
                <button type="button" id="btnResetUserSearch" class="btn-outline" style="padding: 5px 12px; font-size: 12.5px;">Xóa từ khóa tìm kiếm</button>
            </td>
        `;
        tableBody.appendChild(emptyRow);

        emptyRow.querySelector("#btnResetUserSearch").addEventListener("click", function () {
            searchInput.value = "";
            filterUsersTable();
            searchInput.focus();
        });
    }

    function filterUsersTable() {
        const rawKeyword = searchInput.value.trim();
        const normalizedKeyword = removeVietnameseTones(rawKeyword);
        const rows = Array.from(tableBody.querySelectorAll("tr")).filter(r => r.id !== "userSearchEmptyRow");

        let matchCount = 0;
        rows.forEach(row => {
            const rowText = removeVietnameseTones(row.textContent);
            const isMatch = !normalizedKeyword || rowText.includes(normalizedKeyword);
            row.style.display = isMatch ? "" : "none";
            if (isMatch) matchCount++;
        });

        if (matchCount === 0 && rawKeyword !== "") {
            emptyRow.style.display = "";
            document.getElementById("userSearchEmptyText").innerHTML =
                `Không tìm thấy người dùng hoặc tên đăng nhập nào khớp với <strong>"${rawKeyword}"</strong>.`;
        } else {
            emptyRow.style.display = "none";
        }
    }

    // Lọc ngay khi gõ chữ
    searchInput.addEventListener("input", filterUsersTable);

    // Bắt phím Enter (chặn reload trang nếu nằm trong thẻ form)
    searchInput.addEventListener("keydown", function (e) {
        if (e.key === "Enter") {
            e.preventDefault();
            filterUsersTable();
        }
    });
})();// ================= TÌM KIẾM NGƯỜI DÙNG (GÕ LỌC NGAY + ENTER + THÔNG BÁO) =================
(function initUserSearchFilter() {
    // Tự động tìm ô input tìm kiếm trên trang nguoidung.html
    const searchInput =
        document.getElementById("userSearchInput") ||
        document.getElementById("searchUserInput") ||
        document.querySelector('.main-content input[placeholder*="Tìm"], .main-content input[type="search"]');

    const tableBody = document.querySelector(".data-table tbody");
    if (!searchInput || !tableBody) return;

    // Hàm bỏ dấu tiếng Việt để tìm "nguyen van a" vẫn khớp "Nguyễn Văn A"
    function removeVietnameseTones(str) {
        return str
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/đ/g, "d")
            .replace(/Đ/g, "D")
            .toLowerCase();
    }

    // Tạo dòng thông báo khi không tìm thấy kết quả
    let emptyRow = document.getElementById("userSearchEmptyRow");
    if (!emptyRow) {
        const colCount = document.querySelectorAll(".data-table thead th").length || 7;
        emptyRow = document.createElement("tr");
        emptyRow.id = "userSearchEmptyRow";
        emptyRow.style.display = "none";
        emptyRow.innerHTML = `
            <td colspan="${colCount}" style="text-align: center; padding: 24px; color: #64748b;">
                <div id="userSearchEmptyText" style="margin-bottom: 8px; font-size: 13.5px;"></div>
                <button type="button" id="btnResetUserSearch" class="btn-outline" style="padding: 5px 12px; font-size: 12.5px;">Xóa từ khóa tìm kiếm</button>
            </td>
        `;
        tableBody.appendChild(emptyRow);

        emptyRow.querySelector("#btnResetUserSearch").addEventListener("click", function () {
            searchInput.value = "";
            filterUsersTable();
            searchInput.focus();
        });
    }

    function filterUsersTable() {
        const rawKeyword = searchInput.value.trim();
        const normalizedKeyword = removeVietnameseTones(rawKeyword);
        const rows = Array.from(tableBody.querySelectorAll("tr")).filter(r => r.id !== "userSearchEmptyRow");

        let matchCount = 0;
        rows.forEach(row => {
            const rowText = removeVietnameseTones(row.textContent);
            const isMatch = !normalizedKeyword || rowText.includes(normalizedKeyword);
            row.style.display = isMatch ? "" : "none";
            if (isMatch) matchCount++;
        });

        if (matchCount === 0 && rawKeyword !== "") {
            emptyRow.style.display = "";
            document.getElementById("userSearchEmptyText").innerHTML =
                `Không tìm thấy người dùng hoặc tên đăng nhập nào khớp với <strong>"${rawKeyword}"</strong>.`;
        } else {
            emptyRow.style.display = "none";
        }
    }

    // Lọc ngay khi gõ chữ
    searchInput.addEventListener("input", filterUsersTable);

    // Bắt phím Enter (chặn reload trang nếu nằm trong thẻ form)
    searchInput.addEventListener("keydown", function (e) {
        if (e.key === "Enter") {
            e.preventDefault();
            filterUsersTable();
        }
    });
})();// ================= TÌM KIẾM NGƯỜI DÙNG (GÕ LỌC NGAY + ENTER + THÔNG BÁO) =================
(function initUserSearchFilter() {
    // Tự động tìm ô input tìm kiếm trên trang nguoidung.html
    const searchInput =
        document.getElementById("userSearchInput") ||
        document.getElementById("searchUserInput") ||
        document.querySelector('.main-content input[placeholder*="Tìm"], .main-content input[type="search"]');

    const tableBody = document.querySelector(".data-table tbody");
    if (!searchInput || !tableBody) return;

    // Hàm bỏ dấu tiếng Việt để tìm "nguyen van a" vẫn khớp "Nguyễn Văn A"
    function removeVietnameseTones(str) {
        return str
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/đ/g, "d")
            .replace(/Đ/g, "D")
            .toLowerCase();
    }

    // Tạo dòng thông báo khi không tìm thấy kết quả
    let emptyRow = document.getElementById("userSearchEmptyRow");
    if (!emptyRow) {
        const colCount = document.querySelectorAll(".data-table thead th").length || 7;
        emptyRow = document.createElement("tr");
        emptyRow.id = "userSearchEmptyRow";
        emptyRow.style.display = "none";
        emptyRow.innerHTML = `
            <td colspan="${colCount}" style="text-align: center; padding: 24px; color: #64748b;">
                <div id="userSearchEmptyText" style="margin-bottom: 8px; font-size: 13.5px;"></div>
                <button type="button" id="btnResetUserSearch" class="btn-outline" style="padding: 5px 12px; font-size: 12.5px;">Xóa từ khóa tìm kiếm</button>
            </td>
        `;
        tableBody.appendChild(emptyRow);

        emptyRow.querySelector("#btnResetUserSearch").addEventListener("click", function () {
            searchInput.value = "";
            filterUsersTable();
            searchInput.focus();
        });
    }

    function filterUsersTable() {
        const rawKeyword = searchInput.value.trim();
        const normalizedKeyword = removeVietnameseTones(rawKeyword);
        const rows = Array.from(tableBody.querySelectorAll("tr")).filter(r => r.id !== "userSearchEmptyRow");

        let matchCount = 0;
        rows.forEach(row => {
            const rowText = removeVietnameseTones(row.textContent);
            const isMatch = !normalizedKeyword || rowText.includes(normalizedKeyword);
            row.style.display = isMatch ? "" : "none";
            if (isMatch) matchCount++;
        });

        if (matchCount === 0 && rawKeyword !== "") {
            emptyRow.style.display = "";
            document.getElementById("userSearchEmptyText").innerHTML =
                `Không tìm thấy người dùng hoặc tên đăng nhập nào khớp với <strong>"${rawKeyword}"</strong>.`;
        } else {
            emptyRow.style.display = "none";
        }
    }

    // Lọc ngay khi gõ chữ
    searchInput.addEventListener("input", filterUsersTable);

    // Bắt phím Enter (chặn reload trang nếu nằm trong thẻ form)
    searchInput.addEventListener("keydown", function (e) {
        if (e.key === "Enter") {
            e.preventDefault();
            filterUsersTable();
        }
    });
})();// ================= TÌM KIẾM NGƯỜI DÙNG (GÕ LỌC NGAY + ENTER + THÔNG BÁO) =================
(function initUserSearchFilter() {
    // Tự động tìm ô input tìm kiếm trên trang nguoidung.html
    const searchInput =
        document.getElementById("userSearchInput") ||
        document.getElementById("searchUserInput") ||
        document.querySelector('.main-content input[placeholder*="Tìm"], .main-content input[type="search"]');

    const tableBody = document.querySelector(".data-table tbody");
    if (!searchInput || !tableBody) return;

    // Hàm bỏ dấu tiếng Việt để tìm "nguyen van a" vẫn khớp "Nguyễn Văn A"
    function removeVietnameseTones(str) {
        return str
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/đ/g, "d")
            .replace(/Đ/g, "D")
            .toLowerCase();
    }

    // Tạo dòng thông báo khi không tìm thấy kết quả
    let emptyRow = document.getElementById("userSearchEmptyRow");
    if (!emptyRow) {
        const colCount = document.querySelectorAll(".data-table thead th").length || 7;
        emptyRow = document.createElement("tr");
        emptyRow.id = "userSearchEmptyRow";
        emptyRow.style.display = "none";
        emptyRow.innerHTML = `
            <td colspan="${colCount}" style="text-align: center; padding: 24px; color: #64748b;">
                <div id="userSearchEmptyText" style="margin-bottom: 8px; font-size: 13.5px;"></div>
                <button type="button" id="btnResetUserSearch" class="btn-outline" style="padding: 5px 12px; font-size: 12.5px;">Xóa từ khóa tìm kiếm</button>
            </td>
        `;
        tableBody.appendChild(emptyRow);

        emptyRow.querySelector("#btnResetUserSearch").addEventListener("click", function () {
            searchInput.value = "";
            filterUsersTable();
            searchInput.focus();
        });
    }

    function filterUsersTable() {
        const rawKeyword = searchInput.value.trim();
        const normalizedKeyword = removeVietnameseTones(rawKeyword);
        const rows = Array.from(tableBody.querySelectorAll("tr")).filter(r => r.id !== "userSearchEmptyRow");

        let matchCount = 0;
        rows.forEach(row => {
            const rowText = removeVietnameseTones(row.textContent);
            const isMatch = !normalizedKeyword || rowText.includes(normalizedKeyword);
            row.style.display = isMatch ? "" : "none";
            if (isMatch) matchCount++;
        });

        if (matchCount === 0 && rawKeyword !== "") {
            emptyRow.style.display = "";
            document.getElementById("userSearchEmptyText").innerHTML =
                `Không tìm thấy người dùng hoặc tên đăng nhập nào khớp với <strong>"${rawKeyword}"</strong>.`;
        } else {
            emptyRow.style.display = "none";
        }
    }

    // Lọc ngay khi gõ chữ
    searchInput.addEventListener("input", filterUsersTable);

    // Bắt phím Enter (chặn reload trang nếu nằm trong thẻ form)
    searchInput.addEventListener("keydown", function (e) {
        if (e.key === "Enter") {
            e.preventDefault();
            filterUsersTable();
        }
    });
})();
// ================= BẢNG POPUP NHỎ ĐẶT LẠI MẬT KHẨU (NÚT "ĐẶT LẠI MK") =================
(function initResetPasswordPopup() {
    const PWD_MAP_KEY = "bhk_custom_passwords_v1";
    const ROLE_BY_USERNAME = {
        admin: "admin",
        qlcn: "branch_manager",
        nva: "branch_manager",
        qlkho: "warehouse_manager",
        ttb: "warehouse_manager",
        nvkho: "warehouse_staff",
        lvc: "warehouse_staff",
        banhang: "sales_staff",
        ptd: "sales_staff"
    };

    // Tự động tạo bảng popup nhỏ (tương thích cả Dark Mode & Light Mode)
    let modal = document.getElementById("adminResetPwdModal");
    if (!modal) {
        modal = document.createElement("div");
        modal.id = "adminResetPwdModal";
        modal.className = "modal-backdrop";
        modal.innerHTML = `
            <div class="modal-box" style="max-width: 400px; width: 92%;">
                <div class="modal-header" style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 12px;">
                    <div class="card-title" style="font-size: 16px;">Đặt lại mật khẩu</div>
                    <button type="button" class="modal-close" id="closeAdminResetPwdBtn" style="font-size: 20px; background: none; border: none; cursor: pointer; color: inherit;">&times;</button>
                </div>
                <form id="adminResetPwdForm">
                    <div id="adminResetPwdInfo" style="font-size: 13px; padding: 9px 12px; border-radius: 8px; background: rgba(37, 99, 235, 0.1); border: 1px solid rgba(37, 99, 235, 0.25); margin-bottom: 14px; line-height: 1.5;"></div>

                    <div style="margin-bottom: 12px;">
                        <label for="adminNewPwdInput" style="display: block; font-size: 13px; font-weight: 600; margin-bottom: 6px;">Mật khẩu mới</label>
                        <input type="text" id="adminNewPwdInput" class="form-control" placeholder="Nhập mật khẩu mới (tối thiểu 4 ký tự)" required>
                    </div>

                    <div style="margin-bottom: 16px;">
                        <label for="adminConfirmPwdInput" style="display: block; font-size: 13px; font-weight: 600; margin-bottom: 6px;">Xác nhận mật khẩu mới</label>
                        <input type="text" id="adminConfirmPwdInput" class="form-control" placeholder="Nhập lại mật khẩu mới" required>
                    </div>

                    <div id="adminResetPwdError" style="display: none; color: #ef4444; font-size: 12.5px; margin-bottom: 12px;"></div>

                    <div class="modal-footer" style="display: flex; justify-content: flex-end; gap: 8px;">
                        <button type="button" class="btn-outline" id="cancelAdminResetPwdBtn">Hủy</button>
                        <button type="submit" class="btn-primary">Lưu mật khẩu</button>
                    </div>
                </form>
            </div>
        `;
        document.body.appendChild(modal);
    }

    const form = document.getElementById("adminResetPwdForm");
    const infoBox = document.getElementById("adminResetPwdInfo");
    const newPwdInput = document.getElementById("adminNewPwdInput");
    const confirmPwdInput = document.getElementById("adminConfirmPwdInput");
    const errorBox = document.getElementById("adminResetPwdError");

    let currentUsername = "";
    let currentFullName = "";
    let currentMaNV = "";

    function closePopup() {
        modal.classList.remove("open");
    }

    document.getElementById("closeAdminResetPwdBtn").addEventListener("click", closePopup);
    document.getElementById("cancelAdminResetPwdBtn").addEventListener("click", closePopup);
    modal.addEventListener("click", function (e) {
        if (e.target === modal) closePopup();
    });

    // Bắt mọi thao tác click vào chữ/nút "Đặt lại MK" trên bảng
    document.addEventListener("click", function (e) {
        const target = e.target.closest("a, button, span");
        if (!target) return;

        const text = target.textContent.trim();
        if (text !== "Đặt lại MK" && text !== "Đặt lại mật khẩu") return;

        e.preventDefault();
        e.stopImmediatePropagation();

        // Lấy thông tin đúng theo cột của bảng: [0] Mã NV | [1] Họ tên | [2] Vai trò | [3] Chi nhánh | [4] Tên đăng nhập
        const row = target.closest("tr");
        const cells = row ? row.querySelectorAll("td") : [];
        currentMaNV = cells[0]?.textContent.trim() || "";
        currentFullName = cells[1]?.textContent.trim() || "";
        currentUsername = cells[4]?.textContent.trim().toLowerCase() || "";

        infoBox.innerHTML = `Nhân viên: <strong>${currentFullName}</strong> (${currentMaNV})<br>Tên đăng nhập: <strong>${currentUsername}</strong>`;
        newPwdInput.value = "";
        confirmPwdInput.value = "";
        errorBox.style.display = "none";

        modal.classList.add("open");
        setTimeout(() => newPwdInput.focus(), 40);
    }, true);

    form.addEventListener("submit", function (e) {
        e.preventDefault();
        errorBox.style.display = "none";

        const newPwd = newPwdInput.value.trim();
        const confirmPwd = confirmPwdInput.value.trim();

        if (newPwd.length < 4) {
            errorBox.textContent = "Mật khẩu mới phải có ít nhất 4 ký tự.";
            errorBox.style.display = "block";
            return;
        }
        if (newPwd !== confirmPwd) {
            errorBox.textContent = "Mật khẩu xác nhận chưa khớp.";
            errorBox.style.display = "block";
            return;
        }

        // Lưu mật khẩu mới vào localStorage để dùng đăng nhập thật ở login.html
        let pwdMap = {};
        try {
            pwdMap = JSON.parse(localStorage.getItem(PWD_MAP_KEY) || "{}");
        } catch (err) {
            pwdMap = {};
        }

        const mappedRole = ROLE_BY_USERNAME[currentUsername];
        if (mappedRole) pwdMap[mappedRole] = newPwd;
        if (currentUsername) pwdMap[currentUsername] = newPwd;
        localStorage.setItem(PWD_MAP_KEY, JSON.stringify(pwdMap));

        closePopup();

        if (typeof window.pushSystemNotification === "function") {
            window.pushSystemNotification(
                `Đặt lại MK: ${currentFullName}`,
                `Đã cập nhật mật khẩu mới cho tài khoản ${currentUsername}.`
            );
        }
    });
})();
// ================= NÂNG CẤP NÚT THAO TÁC (SỬA / ĐẶT LẠI MK / KHÓA / MỞ KHÓA) =================
(function initUserActionButtons() {
    const LOCKED_USERS_KEY = "bhk_locked_usernames_v1";
    const tableBody = document.querySelector(".data-table tbody");
    if (!tableBody) return;

    // 1. Chèn CSS nút bấm gọn đẹp (tương thích cả Light & Dark mode)
    if (!document.getElementById("userActionBtnStyles")) {
        const style = document.createElement("style");
        style.id = "userActionBtnStyles";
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
                padding: 5px 10px;
                font-size: 12px;
                font-weight: 600;
                border-radius: 6px;
                border: 1px solid transparent;
                cursor: pointer;
                transition: all 0.15s ease;
                white-space: nowrap;
                line-height: 1.2;
            }
            .tbl-btn-edit {
                background: #f8fafc;
                color: #334155;
                border-color: #cbd5e1;
            }
            .tbl-btn-edit:hover {
                background: #e2e8f0;
                color: #0f172a;
            }
            .tbl-btn-reset {
                background: #eff6ff;
                color: #1d4ed8;
                border-color: #bfdbfe;
            }
            .tbl-btn-reset:hover {
                background: #dbeafe;
                border-color: #93c5fd;
            }
            .tbl-btn-lock {
                background: #fef2f2;
                color: #dc2626;
                border-color: #fecaca;
            }
            .tbl-btn-lock:hover {
                background: #fee2e2;
                border-color: #fca5a5;
            }
            .tbl-btn-unlock {
                background: #f0fdf4;
                color: #15803d;
                border-color: #bbf7d0;
            }
            .tbl-btn-unlock:hover {
                background: #dcfce7;
                border-color: #86efac;
            }
            body.dark-mode .tbl-btn-edit {
                background: #1e293b;
                color: #e2e8f0;
                border-color: #334155;
            }
            body.dark-mode .tbl-btn-edit:hover { background: #334155; }
            body.dark-mode .tbl-btn-reset {
                background: rgba(37, 99, 235, 0.18);
                color: #60a5fa;
                border-color: rgba(59, 130, 246, 0.35);
            }
            body.dark-mode .tbl-btn-lock {
                background: rgba(220, 38, 38, 0.18);
                color: #f87171;
                border-color: rgba(248, 113, 113, 0.35);
            }
            body.dark-mode .tbl-btn-unlock {
                background: rgba(22, 163, 74, 0.18);
                color: #4ade80;
                border-color: rgba(74, 222, 128, 0.35);
            }
        `;
        document.head.appendChild(style);
    }

    function getLockedMap() {
        try {
            return JSON.parse(localStorage.getItem(LOCKED_USERS_KEY) || '{"khoa": true}');
        } catch (e) {
            return { khoa: true };
        }
    }

    function saveLockedMap(map) {
        localStorage.setItem(LOCKED_USERS_KEY, JSON.stringify(map));
    }

    // 2. Render lại cột trạng thái & bộ nút bấm cho từng dòng
    function enhanceUserRows() {
        const lockedMap = getLockedMap();
        const rows = Array.from(tableBody.querySelectorAll("tr")).filter(r => r.id !== "userSearchEmptyRow");

        rows.forEach(row => {
            const cells = row.querySelectorAll("td");
            if (cells.length < 7) return;

            const username = cells[4].textContent.trim().toLowerCase();
            const statusCell = cells[5];
            const actionCell = cells[6];

            // Đồng bộ trạng thái khóa từ localStorage (nếu có) hoặc từ HTML ban đầu
            const initialLocked = statusCell.textContent.trim().includes("Đã khóa");
            const isLocked = typeof lockedMap[username] === "boolean" ? lockedMap[username] : initialLocked;

            statusCell.innerHTML = isLocked
                ? `<span class="badge-pill" style="background:#fee2e2;color:#b91c1c;">Đã khóa</span>`
                : `<span class="badge-pill" style="background:#dcfce7;color:#15803d;">Hoạt động</span>`;

            actionCell.style.textAlign = "right";
            actionCell.innerHTML = isLocked
                ? `
                    <div class="tbl-action-group">
                        <button type="button" class="tbl-btn tbl-btn-edit" data-act="edit">Sửa</button>
                        <button type="button" class="tbl-btn tbl-btn-unlock" data-act="unlock">Mở khóa</button>
                    </div>
                `
                : `
                    <div class="tbl-action-group">
                        <button type="button" class="tbl-btn tbl-btn-edit" data-act="edit">Sửa</button>
                        <button type="button" class="tbl-btn tbl-btn-reset" data-act="reset">Đặt lại MK</button>
                        <button type="button" class="tbl-btn tbl-btn-lock" data-act="lock">Khóa</button>
                    </div>
                `;
        });
    }

    // Chạy ngay khi tải trang và theo dõi nếu bảng được render lại
    enhanceUserRows();
    const observer = new MutationObserver(() => {
        observer.disconnect();
        enhanceUserRows();
        observer.observe(tableBody, { childList: true });
    });
    observer.observe(tableBody, { childList: true });

    // 3. Bắt sự kiện bấm nút Khóa / Mở khóa
    tableBody.addEventListener("click", function (e) {
        const btn = e.target.closest(".tbl-btn");
        if (!btn) return;

        const act = btn.getAttribute("data-act");
        if (act !== "lock" && act !== "unlock") return;

        e.preventDefault();
        e.stopImmediatePropagation();

        const row = btn.closest("tr");
        const cells = row.querySelectorAll("td");
        const fullName = cells[1]?.textContent.trim() || "";
        const username = cells[4]?.textContent.trim().toLowerCase() || "";

        if (act === "lock") {
            if (!confirm(`Bạn có chắc muốn KHÓA tài khoản "${fullName}" (${username}) không?\nNhân viên này sẽ không thể đăng nhập cho đến khi được mở khóa.`)) {
                return;
            }
            const map = getLockedMap();
            map[username] = true;
            saveLockedMap(map);
            enhanceUserRows();

            if (typeof window.pushSystemNotification === "function") {
                window.pushSystemNotification(`Đã khóa tài khoản: ${fullName}`, `Tài khoản ${username} đã bị tạm khóa đăng nhập.`);
            }
        } else if (act === "unlock") {
            const map = getLockedMap();
            map[username] = false;
            saveLockedMap(map);
            enhanceUserRows();

            if (typeof window.pushSystemNotification === "function") {
                window.pushSystemNotification(`Đã mở khóa: ${fullName}`, `Tài khoản ${username} đã được kích hoạt hoạt động trở lại.`);
            }
        }
    });
})();