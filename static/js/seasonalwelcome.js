(function () {
    const SESSION_KEY = "bhk_seasonal_welcome_shown";
    const DURATION_MS = 4000; // Thời gian hiển thị: 4000ms = 4 giây (có thể đổi thành 3000 - 5000)

    // Nếu trong phiên đăng nhập này đã chào rồi thì bỏ qua
    if (sessionStorage.getItem(SESSION_KEY) === "1") return;
    sessionStorage.setItem(SESSION_KEY, "1");

    // 1. Tự chọn chủ đề theo ngày/tháng hiện tại
    function getSeasonalTheme() {
        const now = new Date();
        const m = now.getMonth() + 1;
        const d = now.getDate();

        // Tháng 12: Noel
        if (m === 12) {
            return {
                badge: "GIÁNG SINH AN LÀNH",
                icon: "🎄",
                title: "Merry Christmas!",
                subtitle: "Chúc bạn một ngày làm việc ấm áp và hiệu quả.",
                accent: "#dc2626",
                bgGradient: "linear-gradient(135deg, #0f172a 0%, #1e293b 55%, #14532d 100%)",
                decor: "❄️ ✨ 🎁",
                progressColor: "linear-gradient(90deg, #ef4444, #22c55e, #facc15)"
            };
        }
        // Tháng 1 - Tháng 2: Tết Nguyên Đán / Năm mới
        if (m === 1 || m === 2) {
            return {
                badge: "CHÚC MỪNG NĂM MỚI",
                icon: "🧧",
                title: "An Khang Thịnh Vượng!",
                subtitle: "Khởi đầu năm mới thật suôn sẻ và bứt phá.",
                accent: "#eab308",
                bgGradient: "linear-gradient(135deg, #7f1d1d 0%, #991b1b 60%, #b45309 100%)",
                decor: "🌸 🏮 ✨",
                progressColor: "linear-gradient(90deg, #facc15, #fb923c)"
            };
        }
        // 30/4 - 1/5
        if ((m === 4 && d >= 28) || (m === 5 && d <= 2)) {
            return {
                badge: "NGÀY LỄ 30/4 - 1/5",
                icon: "🇻🇳",
                title: "Chào mừng ngày lễ lớn!",
                subtitle: "Chúc bạn một kỳ nghỉ vui vẻ và tràn đầy năng lượng.",
                accent: "#ef4444",
                bgGradient: "linear-gradient(135deg, #991b1b 0%, #1e293b 100%)",
                decor: "⭐ ✨ 🎉",
                progressColor: "linear-gradient(90deg, #ef4444, #facc15)"
            };
        }
        // Ngày thường
        return {
            badge: "BÁN HÀNG & KHO ĐA CHI NHÁNH",
            icon: "👋",
            title: "Chào mừng trở lại!",
            subtitle: "Đang chuẩn bị không gian làm việc cho bạn...",
            accent: "#3b82f6",
            bgGradient: "linear-gradient(135deg, #0f172a 0%, #1e3a8a 100%)",
            decor: "✨ 📊 ⚡",
            progressColor: "linear-gradient(90deg, #3b82f6, #38bdf8)"
        };
    }

    function showWelcomeModal() {
        const theme = getSeasonalTheme();

        const style = document.createElement("style");
        style.textContent = `
            .sw-overlay {
                position: fixed;
                inset: 0;
                background: rgba(15, 23, 42, 0.55);
                backdrop-filter: blur(5px);
                display: flex;
                align-items: center;
                justify-content: center;
                z-index: 10000;
                opacity: 0;
                transition: opacity 0.35s ease;
                font-family: system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
            }
            .sw-overlay.show { opacity: 1; }
            .sw-card {
                width: 340px;
                max-width: 90vw;
                padding: 28px 24px 22px;
                border-radius: 18px;
                background: ${theme.bgGradient};
                color: #f8fafc;
                text-align: center;
                box-shadow: 0 24px 48px rgba(0, 0, 0, 0.38);
                border: 1px solid rgba(255, 255, 255, 0.16);
                position: relative;
                transform: translateY(14px) scale(0.96);
                transition: transform 0.35s cubic-bezier(0.22, 1, 0.36, 1);
            }
            .sw-overlay.show .sw-card {
                transform: translateY(0) scale(1);
            }
            .sw-badge {
                display: inline-block;
                font-size: 10.5px;
                font-weight: 700;
                letter-spacing: 0.08em;
                padding: 4px 10px;
                border-radius: 999px;
                background: rgba(255, 255, 255, 0.14);
                color: #f8fafc;
                margin-bottom: 14px;
            }
            .sw-icon {
                font-size: 46px;
                line-height: 1;
                margin-bottom: 10px;
                animation: sw-bounce 1.6s ease-in-out infinite;
            }
            @keyframes sw-bounce {
                0%, 100% { transform: translateY(0); }
                50% { transform: translateY(-6px); }
            }
            .sw-title {
                font-size: 21px;
                font-weight: 700;
                margin: 0 0 6px;
                color: #fff;
            }
            .sw-sub {
                font-size: 13px;
                color: rgba(241, 245, 249, 0.85);
                margin: 0 0 18px;
                line-height: 1.45;
            }
            .sw-decor {
                font-size: 14px;
                letter-spacing: 6px;
                margin-bottom: 16px;
                opacity: 0.9;
            }
            .sw-progress-track {
                width: 100%;
                height: 5px;
                background: rgba(255, 255, 255, 0.16);
                border-radius: 999px;
                overflow: hidden;
                margin-bottom: 12px;
            }
            .sw-progress-bar {
                height: 100%;
                width: 0%;
                background: ${theme.progressColor};
                border-radius: 999px;
                transition: width ${DURATION_MS}ms linear;
            }
            .sw-footer {
                display: flex;
                align-items: center;
                justify-content: space-between;
                font-size: 11.5px;
                color: rgba(226, 232, 240, 0.78);
            }
            .sw-skip-btn {
                background: transparent;
                border: none;
                color: #f8fafc;
                font-size: 12px;
                font-weight: 600;
                cursor: pointer;
                padding: 2px 6px;
                border-radius: 6px;
            }
            .sw-skip-btn:hover {
                background: rgba(255, 255, 255, 0.14);
            }
        `;
        document.head.appendChild(style);

        const overlay = document.createElement("div");
        overlay.className = "sw-overlay";
        overlay.innerHTML = `
            <div class="sw-card">
                <div class="sw-badge">${theme.badge}</div>
                <div class="sw-icon">${theme.icon}</div>
                <h2 class="sw-title">${theme.title}</h2>
                <p class="sw-sub">${theme.subtitle}</p>
                <div class="sw-decor">${theme.decor}</div>
                <div class="sw-progress-track">
                    <div class="sw-progress-bar" id="swProgressBar"></div>
                </div>
                <div class="sw-footer">
                    <span>Đang tải hệ thống...</span>
                    <button type="button" class="sw-skip-btn" id="swSkipBtn">Bỏ qua ›</button>
                </div>
            </div>
        `;
        document.body.appendChild(overlay);

        function closeModal() {
            overlay.classList.remove("show");
            setTimeout(() => overlay.remove(), 350);
        }

        const timer = setTimeout(closeModal, DURATION_MS);

        overlay.querySelector("#swSkipBtn").addEventListener("click", () => {
            clearTimeout(timer);
            closeModal();
        });

        // Kích hoạt hiệu ứng hiện & chạy thanh loading
        requestAnimationFrame(() => {
            overlay.classList.add("show");
            const bar = overlay.querySelector("#swProgressBar");
            if (bar) bar.style.width = "100%";
        });
    }

    if (document.readyState === "loading") {
        document.addEventListener("DOMContentLoaded", showWelcomeModal);
    } else {
        showWelcomeModal();
    }
})();