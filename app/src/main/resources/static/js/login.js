document.addEventListener("DOMContentLoaded", function () {
    const ROLE_KEY = "bhk_current_role_v1";
    const THEME_KEY = "bhk_dark_mode_v1";
    const ADMIN_NOTIF_KEY = "bhk_system_notifications_v1_admin";

    if (localStorage.getItem(THEME_KEY) === "true") {
        document.body.classList.add("dark-mode");
    }

    const DB_ROLE_MAP = {
        QUAN_TRI: "admin",
        QL_CHI_NHANH: "branch_manager",
        QL_KHO: "warehouse_manager",
        NV_KHO: "warehouse_staff",
        NV_BAN_HANG: "sales_staff"
    };

    const loginForm = document.getElementById("loginForm");
    const usernameInput = document.getElementById("usernameInput");
    const passwordInput = document.getElementById("passwordInput");
    const errorBox = document.getElementById("loginErrorBox");
    const successBox = document.getElementById("loginSuccessBox");

    loginForm.addEventListener("submit", async function (e) {
        e.preventDefault();
        errorBox.style.display = "none";
        successBox.style.display = "none";

        const username = usernameInput.value.trim();
        const password = passwordInput.value;

        if (!username || !password) {
            errorBox.textContent = "Vui lòng nhập đầy đủ tên đăng nhập và mật khẩu.";
            errorBox.style.display = "block";
            return;
        }

        try {
            const res = await DT02.login(username, password);
            try {
                const me = await DT02.me();
                if (me && me.user && DB_ROLE_MAP[me.user.MaVaiTro]) {
                    localStorage.setItem(ROLE_KEY, DB_ROLE_MAP[me.user.MaVaiTro]);
                }
            } catch (_) {}
            window.location.href = res.redirect || "/";
        } catch (err) {
            errorBox.textContent = err.message || "Tên đăng nhập hoặc mật khẩu không đúng (tài khoản mẫu: admin, cn01.ql, kho01.ql, kho01.nv, bh01.nv / Admin@123).";
            errorBox.style.display = "block";
        }
    });

    // Modal gửi yêu cầu cấp lại mật khẩu
    const forgotModal = document.getElementById("forgotPwdModal");
    const forgotAlertBox = document.getElementById("forgotAlertBox");
    const forgotRequestForm = document.getElementById("forgotRequestForm");
    const reqFullNameInput = document.getElementById("reqFullNameInput");
    const reqUsernameInput = document.getElementById("reqUsernameInput");
    const reqEmailInput = document.getElementById("reqEmailInput");
    const reqReasonInput = document.getElementById("reqReasonInput");

    function openForgotModal() {
        if (!forgotModal) return;
        forgotAlertBox.style.display = "none";
        reqUsernameInput.value = usernameInput.value.trim();
        reqFullNameInput.value = "";
        reqEmailInput.value = "";
        reqReasonInput.value = "";
        forgotModal.classList.add("open");
    }

    function closeForgotModal() {
        if (forgotModal) forgotModal.classList.remove("open");
    }

    document.getElementById("openForgotPwdBtn")?.addEventListener("click", openForgotModal);
    document.getElementById("closeForgotPwdBtn")?.addEventListener("click", closeForgotModal);
    document.getElementById("cancelForgotBtn")?.addEventListener("click", closeForgotModal);

    forgotModal?.addEventListener("click", function (e) {
        if (e.target === forgotModal) closeForgotModal();
    });
    document.addEventListener("keydown", function (e) {
        if (e.key === "Escape" && forgotModal?.classList.contains("open")) {
            closeForgotModal();
        }
    });

    forgotRequestForm?.addEventListener("submit", function (e) {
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
        } catch (_) {}

        closeForgotModal();
        errorBox.style.display = "none";
        successBox.innerHTML = `Đã gửi yêu cầu cấp lại mật khẩu cho tài khoản <strong>${username}</strong>. Quản trị viên sẽ kiểm tra và phản hồi qua email <strong>${email}</strong>.`;
        successBox.style.display = "block";
    });
});
