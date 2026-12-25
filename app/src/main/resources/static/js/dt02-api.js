/**
 * DT02 API Client dung chung cho toan bo giao dien Thymeleaf.
 * Tu dong gui cookie phien Spring Security, bat loi SQL (50001-50132) tu GlobalExceptionHandler
 * va hien thong bao toast gon gang.
 */
window.DT02 = (function () {
    let cachedMe = null;

    async function request(method, url, body) {
        const opts = {
            method,
            credentials: "same-origin",
            headers: { "Accept": "application/json" }
        };
        if (body !== undefined && body !== null) {
            opts.headers["Content-Type"] = "application/json";
            opts.body = JSON.stringify(body);
        }

        const res = await fetch(url, opts);
        if (res.status === 401 && !window.location.pathname.endsWith("/login.html")) {
            window.location.href = "/login.html";
            throw new Error("Phiên đăng nhập đã hết hạn.");
        }

        const text = await res.text();
        let data = null;
        try {
            data = text ? JSON.parse(text) : null;
        } catch (e) {
            data = { message: text };
        }

        if (!res.ok) {
            const codePrefix = data && data.sqlErrorCode ? `[SQL ${data.sqlErrorCode}] ` : "";
            const msg = (data && data.message) ? data.message : `Lỗi HTTP ${res.status}`;
            const err = new Error(codePrefix + msg);
            err.status = res.status;
            err.sqlErrorCode = data ? data.sqlErrorCode : null;
            showToast(err.message, "error");
            throw err;
        }
        return data;
    }

    async function login(username, password) {
        const form = new URLSearchParams();
        form.set("username", username);
        form.set("password", password);
        const res = await fetch("/api/auth/login", {
            method: "POST",
            credentials: "same-origin",
            headers: {
                "Content-Type": "application/x-www-form-urlencoded",
                "Accept": "application/json"
            },
            body: form.toString()
        });
        const data = await res.json();
        if (!res.ok) {
            throw new Error(data.message || "Đăng nhập thất bại.");
        }
        cachedMe = null;
        return data;
    }

    async function logout() {
        cachedMe = null;
        await fetch("/api/auth/logout", { method: "POST", credentials: "same-origin" });
        window.location.href = "/login.html";
    }

    async function me(forceRefresh = false) {
        if (!forceRefresh && cachedMe) return cachedMe;
        cachedMe = await request("GET", "/api/auth/me");
        return cachedMe;
    }

    function esc(str) {
        return String(str ?? "")
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;");
    }

    function formatMoney(value) {
        return Number(value || 0).toLocaleString("vi-VN") + " đ";
    }

    function formatNumber(value) {
        const num = Number(value || 0);
        return Number.isInteger(num) ? num.toLocaleString("vi-VN") : num.toLocaleString("vi-VN", { maximumFractionDigits: 3 });
    }

    function formatDate(iso) {
        if (!iso) return "—";
        const d = new Date(iso);
        if (isNaN(d.getTime())) return String(iso);
        const dd = String(d.getDate()).padStart(2, "0");
        const mm = String(d.getMonth() + 1).padStart(2, "0");
        const yyyy = d.getFullYear();
        const hh = String(d.getHours()).padStart(2, "0");
        const mi = String(d.getMinutes()).padStart(2, "0");
        return `${dd}/${mm}/${yyyy} ${hh}:${mi}`;
    }

    function formatDateShort(iso) {
        if (!iso) return "—";
        const d = new Date(iso);
        if (isNaN(d.getTime())) return String(iso);
        const dd = String(d.getDate()).padStart(2, "0");
        const mm = String(d.getMonth() + 1).padStart(2, "0");
        const hh = String(d.getHours()).padStart(2, "0");
        const mi = String(d.getMinutes()).padStart(2, "0");
        return `${dd}/${mm} ${hh}:${mi}`;
    }

    function initials(name) {
        const parts = String(name || "?").trim().split(/\s+/);
        if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
        return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
    }

    function paymentLabel(code) {
        switch (String(code || "").toUpperCase()) {
            case "TIEN_MAT": return "Tiền mặt";
            case "CHUYEN_KHOAN": return "Chuyển khoản";
            case "THE": return "Thẻ";
            default: return code || "—";
        }
    }

    function statusBadge(status) {
        const s = String(status || "").toUpperCase();
        const map = {
            NHAP: ["Nháp", "badge-neutral"],
            CHO_DUYET: ["Chờ duyệt", "badge-warning"],
            DA_DUYET: ["Đã duyệt", "badge-success"],
            TU_CHOI: ["Từ chối", "badge-danger"],
            DA_HUY: ["Đã hủy", "badge-danger"],
            DANG_VAN_CHUYEN: ["Đang vận chuyển", "badge-warning"],
            HOAN_TAT: ["Hoàn tất", "badge-success"],
            DA_THANH_TOAN: ["Hoàn tất", "badge-success"],
            DOI_TRA_MOT_PHAN: ["Đổi trả một phần", "badge-warning"],
            DA_DOI_TRA: ["Đã đổi trả", "badge-info"]
        };
        const [label, cls] = map[s] || [status || "—", "badge-neutral"];
        return `<span class="badge ${cls}">${esc(label)}</span>`;
    }

    function showToast(message, type = "success") {
        let container = document.getElementById("dt02ToastContainer");
        if (!container) {
            container = document.createElement("div");
            container.id = "dt02ToastContainer";
            container.style.cssText =
                "position:fixed;bottom:20px;right:20px;z-index:9999;display:flex;flex-direction:column;gap:8px;max-width:420px;";
            document.body.appendChild(container);
        }
        const toast = document.createElement("div");
        const isErr = type === "error";
        toast.style.cssText =
            `padding:12px 16px;border-radius:10px;font-size:13px;line-height:1.45;box-shadow:0 10px 28px rgba(0,0,0,0.18);` +
            `background:${isErr ? "#fef2f2" : "#f0fdf4"};color:${isErr ? "#991b1b" : "#166534"};` +
            `border-left:4px solid ${isErr ? "#dc2626" : "#16a34a"};`;
        toast.textContent = message;
        container.appendChild(toast);
        setTimeout(() => toast.remove(), 4800);
    }

    return {
        get: (url) => request("GET", url),
        post: (url, body) => request("POST", url, body),
        put: (url, body) => request("PUT", url, body),
        del: (url) => request("DELETE", url),
        me,
        login,
        logout,
        esc,
        formatMoney,
        formatNumber,
        formatDate,
        formatDateShort,
        initials,
        paymentLabel,
        statusBadge,
        showToast
    };
})();
