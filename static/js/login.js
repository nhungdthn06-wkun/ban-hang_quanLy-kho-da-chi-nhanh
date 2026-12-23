document.addEventListener("DOMContentLoaded", function () {
    const ROLE_KEY = "bhk_current_role_v1";
    const THEME_KEY = "bhk_dark_mode_v1";
    const PWD_MAP_KEY = "bhk_custom_passwords_v1";
    const ADMIN_NOTIF_KEY = "bhk_system_notifications_v1_admin";
    const DEFAULT_PASSWORD = "123456";

    if (localStorage.getItem(THEME_KEY) === "true") {
        document.body.classList.add("dark-mode");
    }

    const ACCOUNTS = {
        admin: { role: "admin", name: "Admin hệ thống", home: "nguoidung.html" },
        qlcn: { role: "branch_manager", name: "Nguyễn Văn A", home: "tongquanchinhanh.html" },
        nva: { role: "branch_manager", name: "Nguyễn Văn A", home: "tongquanchinhanh.html" },
        qlkho: { role: "warehouse_manager", name: "Trần Thị B", home: "duyetphieu.html" },
        ttb: { role: "warehouse_manager", name: "Trần Thị B", home: "duyetphieu.html" },
        nvkho: { role: "warehouse_staff", name: "Lê Văn C", home: "phieunhap.html" },
        lvc: { role: "warehouse_staff", name: "Lê Văn C", home: "phieunhap.html" },
        banhang: { role: "sales_staff", name: "Phạm Thu D", home: "laphoadon.html" },
        ptd: { role: "sales_staff", name: "Phạm Thu D", home: "laphoadon.html" }
    };

    const HOME_BY_ROLE = {
        admin: "nguoidung.html",
        branch_manager: "tongquanchinhanh.html",
        warehouse_manager: "duyetphieu.html",
        warehouse_staff: "phieunhap.html",
        sales_staff: "laphoadon.html"
    };

    function getExpectedPassword(username, role) {
        try {
            const customPwds = JSON.parse(localStorage.getItem(PWD_MAP_KEY) || "{}");
            return customPwds[username] || customPwds[role] || DEFAULT_PASSWORD;
        } catch (e) {
            return DEFAULT_PASSWORD;
        }
    }

    function loginAsRole(role) {
        const targetPage = HOME_BY_ROLE[role];
        if (!targetPage) return;
        localStorage.setItem(ROLE_KEY, role);
        window.location.href = targetPage;
    }

    // 1. Xử lý đăng nhập form chính
    const loginForm = document.getElementById("loginForm");
    const usernameInput = document.getElementById("usernameInput");
    const passwordInput = document.getElementById("passwordInput");
    const errorBox = document.getElementById("loginErrorBox");
    const successBox = document.getElementById("loginSuccessBox");

    loginForm.addEventListener("submit", function (e) {
        e.preventDefault();
        errorBox.style.display = "none";
        successBox.style.display = "none";

        const username = usernameInput.value.trim().toLowerCase();
        const password = passwordInput.value.trim();
        const acc = ACCOUNTS[username];

        if (!acc) {
            errorBox.textContent = "Tên đăng nhập không tồn tại. Thử: admin, qlcn (nva), qlkho (ttb), nvkho (lvc), banhang (ptd).";
            errorBox.style.display = "block";
            return;
        }
        // Kiểm tra tài khoản có đang bị Admin khóa không
        try {
            const lockedUsers = JSON.parse(localStorage.getItem("bhk_locked_usernames_v1") || '{"khoa": true}');
            if (lockedUsers[username]) {
                errorBox.textContent = "Tài khoản này hiện đang bị khóa. Vui lòng liên hệ Quản trị viên để mở khóa.";
                errorBox.style.display = "block";
                return;
            }
        } catch (err) {}

        const expectedPwd = getExpectedPassword(username, acc.role);
        if (password !== expectedPwd) {
            errorBox.textContent = "Mật khẩu không chính xác. Vui lòng thử lại hoặc bấm \"Quên mật khẩu?\" để gửi yêu cầu cấp lại.";
            errorBox.style.display = "block";
            return;
        }

        loginAsRole(acc.role);
    });

    // 2. Xử lý Modal gửi yêu cầu xin cấp lại mật khẩu
    const forgotModal = document.getElementById("forgotPwdModal");
    const forgotAlertBox = document.getElementById("forgotAlertBox");
    const forgotRequestForm = document.getElementById("forgotRequestForm");
    const reqFullNameInput = document.getElementById("reqFullNameInput");
    const reqUsernameInput = document.getElementById("reqUsernameInput");
    const reqEmailInput = document.getElementById("reqEmailInput");
    const reqReasonInput = document.getElementById("reqReasonInput");

    function openForgotModal() {
        forgotAlertBox.style.display = "none";
        const typedUser = usernameInput.value.trim();
        reqUsernameInput.value = typedUser;
        reqFullNameInput.value = ACCOUNTS[typedUser.toLowerCase()]?.name || "";
        reqEmailInput.value = "";
        reqReasonInput.value = "";
        forgotModal.classList.add("open");
    }

    function closeForgotModal() {
        forgotModal.classList.remove("open");
    }

    document.getElementById("openForgotPwdBtn").addEventListener("click", openForgotModal);
    document.getElementById("closeForgotPwdBtn").addEventListener("click", closeForgotModal);
    document.getElementById("cancelForgotBtn").addEventListener("click", closeForgotModal);

    forgotModal.addEventListener("click", function (e) {
        if (e.target === forgotModal) closeForgotModal();
    });
    document.addEventListener("keydown", function (e) {
        if (e.key === "Escape" && forgotModal.classList.contains("open")) {
            closeForgotModal();
        }
    });

    forgotRequestForm.addEventListener("submit", function (e) {
        e.preventDefault();
        forgotAlertBox.style.display = "none";

        const fullName = reqFullNameInput.value.trim();
        const username = reqUsernameInput.value.trim();
        const email = reqEmailInput.value.trim();
        const reason = reqReasonInput.value.trim();

        if (!fullName || !username || !email) {
            forgotAlertBox.textContent = "Vui lòng điền đầy đủ Họ tên, Tên đăng nhập và Email liên hệ.";
            forgotAlertBox.style.display = "block";
            return;
        }

        try {
            const now = new Date();
            const timeStr = `${String(now.getDate()).padStart(2, "0")}/${String(now.getMonth() + 1).padStart(2, "0")} ${String(now.getHours()).padStart(2, "0")}:${String(now.getMinutes()).padStart(2, "0")}`;
            const currentAdminNotifs = JSON.parse(localStorage.getItem(ADMIN_NOTIF_KEY) || "[]");

            currentAdminNotifs.unshift({
                id: Date.now(),
                title: `Yêu cầu cấp lại mật khẩu (${username})`,
                desc: `${fullName} · Email: ${email}${reason ? ` · Lý do: ${reason}` : ""}`,
                time: timeStr,
                unread: true
            });
            localStorage.setItem(ADMIN_NOTIF_KEY, JSON.stringify(currentAdminNotifs.slice(0, 25)));
        } catch (err) {}

        closeForgotModal();
        errorBox.style.display = "none";
        successBox.innerHTML = `Đã gửi yêu cầu cấp lại mật khẩu cho tài khoản <strong>${username}</strong>. Quản trị viên sẽ kiểm tra và phản hồi qua email <strong>${email}</strong>.`;
        successBox.style.display = "block";
    });
});