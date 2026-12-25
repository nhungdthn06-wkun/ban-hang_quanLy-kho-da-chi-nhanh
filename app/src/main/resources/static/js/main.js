document.addEventListener("DOMContentLoaded", function () {
    const STORAGE_KEY = "bhk_system_notifications_v1";
    const THEME_KEY = "bhk_dark_mode_v1";
    const ROLE_KEY = "bhk_current_role_v1";

    // ================= 0. BẢNG CẤU HÌNH MENU CHUẨN CHO CẢ 5 VAI TRÒ =================
    const ROLE_CONFIG = {
        admin: {
            groupTitle: "QUẢN TRỊ VIÊN",
            avatar: "AD",
            name: "Admin hệ thống",
            roleLabel: "Quản trị viên",
            menus: [
                { label: "Người dùng và tài khoản", href: "nguoidung.html" },
                { label: "Phân công kho", href: "phancong.html" },
                { label: "Giá bán", href: "giaban.html" },
                { label: "Sản phẩm", href: "sanpham.html" },
                { label: "Chi nhánh và kho", href: "chinhanhkho.html" },
                { label: "Báo cáo doanh thu", href: "baocaodoanhthuadmin.html" },
                { label: "Nhà cung cấp", href: "nhacungcap.html" },
                { label: "Tham số hệ thống", href: "thamsohethong.html" },
                { label: "Nhật ký hoạt động", href: "nhatkyhoatdong.html" },
                { label: "Sao lưu và phục hồi", href: "saoluuphuchoi.html" }
            ]
        },
        branch_manager: {
            groupTitle: "QUẢN LÝ CHI NHÁNH",
            avatar: "NA",
            name: "Nguyễn Văn A",
            roleLabel: "Quản lý chi nhánh",
            menus: [
                { label: "Tổng quan chi nhánh", href: "tongquanchinhanh.html" },
                { label: "Duyệt yêu cầu hủy/đổi trả", href: "duyetyeucau.html" },
                { label: "Báo cáo doanh thu", href: "baocaodoanhthu.html" },
                { label: "Danh sách hóa đơn", href: "hoadon.html" },
                { label: "Tồn kho chi nhánh", href: "tonkhochinhanh.html" },
                { label: "Tra cứu giá", href: "tracuugia.html" }
            ]
        },
        warehouse_manager: {
            groupTitle: "QUẢN LÝ KHO",
            avatar: "TB",
            name: "Trần Thị B",
            roleLabel: "Quản lý kho",
            menus: [
                { label: "Duyệt phiếu kho", href: "duyetphieu.html" },
                { label: "Tồn kho & cảnh báo", href: "tonkhovagiatri.html" },
                { label: "Duyệt kiểm kê", href: "duyetkiemke.html" },
                { label: "Điều chuyển kho", href: "dieuchuyenkhoql.html" },
                { label: "Lịch sử giao dịch", href: "lichsugiaodich.html" }
            ]
        },
        warehouse_staff: {
            groupTitle: "NHÂN VIÊN KHO",
            avatar: "LC",
            name: "Lê Văn C",
            roleLabel: "Nhân viên kho",
            menus: [
                { label: "Phiếu nhập kho", href: "phieunhap.html" },
                { label: "Phiếu xuất kho", href: "phieuxuat.html" },
                { label: "Kiểm kê kho", href: "kiemke.html" },
                { label: "Điều chuyển kho", href: "dieuchuyenkho.html" }
            ]
        },
        sales_staff: {
            groupTitle: "NHÂN VIÊN BÁN HÀNG",
            avatar: "PD",
            name: "Phạm Thu D",
            roleLabel: "Nhân viên bán hàng",
            menus: [
                { label: "Lập hóa đơn", href: "laphoadon.html" },
                { label: "Hóa đơn đã lập", href: "hoadondalap.html" },
                { label: "Đổi trả / hủy đơn", href: "doitrahuydon.html" },
                { label: "Tra cứu giá và tồn", href: "tracuugiavaton.html" },
                { label: "Khách hàng", href: "khachhang.html" }
            ]
        }
    };

    // ================= 1. TỰ ĐỘNG RENDER SIDEBAR THEO ĐÚNG VAI TRÒ =================
    const currentFile = window.location.pathname.split("/").pop() || "";
    const activeRole = localStorage.getItem(ROLE_KEY);
    const sidebar = document.querySelector(".sidebar");

    if (sidebar && activeRole && ROLE_CONFIG[activeRole]) {
        const cfg = ROLE_CONFIG[activeRole];
        const navItemsHtml = cfg.menus.map(item => {
            const isActive = currentFile === item.href;
            return `<li class="nav-item"><a href="${item.href}" class="nav-link ${isActive ? "active" : ""}">${item.label}</a></li>`;
        }).join("");

        sidebar.innerHTML = `
            <div>
                <div class="sidebar-brand">Bán hàng & Kho</div>

                <div class="sidebar-search">
                    <input type="text" id="sidebarSearchInput" placeholder="Tìm kiếm">
                    <span class="shortcut-badge">Ctrl K</span>
                </div>

                <div class="menu-group-title">${cfg.groupTitle}</div>
                <ul class="nav-list">
                    ${navItemsHtml}
                </ul>
            </div>

            <div class="sidebar-user">
                <div class="user-info-left">
                    <div class="user-avatar" id="sidebarUserAvatar">${cfg.avatar}</div>
                    <div class="user-details">
                        <div class="user-name" id="sidebarUserName">${cfg.name}</div>
                        <div class="user-role" id="sidebarUserRole">${cfg.roleLabel}</div>
                    </div>
                </div>
                <button type="button" id="logoutBtn" class="btn-logout-icon" title="Đăng xuất / Đổi tài khoản">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/>
                        <path d="M3 3v5h5"/>
                        <path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/>
                        <path d="M16 16h5v5"/>
                    </svg>
                </button>
            </div>
        `;
    }

    // ================= 2. CHẾ ĐỘ ĐÈN NỀN SÁNG / TỐI =================
    const themeBtn = document.querySelector('.header-actions .icon-btn[title="Giao diện tối"]');

    function applyTheme(isDark) {
        document.body.classList.toggle("dark-mode", isDark);
        if (themeBtn) {
            themeBtn.textContent = isDark ? "☀" : "☾";
            themeBtn.title = isDark ? "Giao diện sáng" : "Giao diện tối";
        }
    }

    const savedDark = localStorage.getItem(THEME_KEY) === "true";
    applyTheme(savedDark);

    if (themeBtn) {
        themeBtn.addEventListener("click", function () {
            const nextDark = !document.body.classList.contains("dark-mode");
            localStorage.setItem(THEME_KEY, String(nextDark));
            applyTheme(nextDark);
        });
    }

    // ================= 3. HỆ THỐNG THÔNG BÁO (NÚT CHUÔNG) =================
    const defaultNotifications = [
        {
            id: 1,
            title: "Phiếu nhập PN-0012 chờ duyệt",
            desc: "Lê Văn C vừa gửi phiếu nhập kho tại Kho Hà Nội 1.",
            time: "10 phút trước",
            unread: true
        },
        {
            id: 2,
            title: "Cập nhật giá bán SKU0012",
            desc: "Admin hệ thống điều chỉnh giá Tai nghe không dây thành 890.000 đ.",
            time: "Hôm nay 08:45",
            unread: true
        },
        {
            id: 3,
            title: "Cảnh báo tồn kho thấp",
            desc: "Áo hoodie xám (M) tại KHO01 chỉ còn 3 sản phẩm (dưới ngưỡng 10).",
            time: "Hôm qua",
            unread: false
        }
    ];

    function getNotifications() {
        try {
            const raw = localStorage.getItem(STORAGE_KEY);
            if (!raw) {
                localStorage.setItem(STORAGE_KEY, JSON.stringify(defaultNotifications));
                return defaultNotifications;
            }
            return JSON.parse(raw);
        } catch (e) {
            return defaultNotifications;
        }
    }

    function saveNotifications(list) {
        localStorage.setItem(STORAGE_KEY, JSON.stringify(list));
    }

    function formatNowTime() {
        const now = new Date();
        const hh = String(now.getHours()).padStart(2, "0");
        const mm = String(now.getMinutes()).padStart(2, "0");
        const dd = String(now.getDate()).padStart(2, "0");
        const mon = String(now.getMonth() + 1).padStart(2, "0");
        return `${dd}/${mon} ${hh}:${mm}`;
    }

    const bellBtn = document.querySelector('.header-actions .icon-btn[title="Thông báo"]');
    let popover = null;

    if (bellBtn) {
        popover = document.createElement("div");
        popover.className = "notif-popover";
        popover.id = "systemNotifPopover";
        popover.innerHTML = `
            <div class="notif-popover-header">
                <span class="notif-popover-title">Thông báo hệ thống</span>
                <div class="notif-popover-actions">
                    <button type="button" class="notif-text-btn" id="btnMarkAllRead">Đọc tất cả</button>
                    <button type="button" class="notif-text-btn" id="btnClearNotifs" style="color: #64748b;">Xóa</button>
                </div>
            </div>
            <div class="notif-list-body" id="systemNotifList"></div>
        `;
        document.body.appendChild(popover);

        bellBtn.addEventListener("click", function (e) {
            e.stopPropagation();
            if (helpPopover) helpPopover.classList.remove("open");
            popover.classList.toggle("open");
        });

        popover.addEventListener("click", function (e) {
            e.stopPropagation();
        });

        document.getElementById("btnMarkAllRead").addEventListener("click", function () {
            const list = getNotifications().map(item => ({ ...item, unread: false }));
            saveNotifications(list);
            renderNotifications();
        });

        document.getElementById("btnClearNotifs").addEventListener("click", function () {
            saveNotifications([]);
            renderNotifications();
        });
    }

    function renderNotifications() {
        if (!bellBtn || !popover) return;
        const list = getNotifications();
        const unreadCount = list.filter(item => item.unread).length;

        const oldDot = bellBtn.querySelector(".notif-dot");
        if (oldDot) oldDot.remove();
        let badge = bellBtn.querySelector(".notif-badge-count");

        if (unreadCount > 0) {
            if (!badge) {
                badge = document.createElement("span");
                badge.className = "notif-badge-count";
                bellBtn.appendChild(badge);
            }
            badge.textContent = unreadCount > 9 ? "9+" : unreadCount;
        } else if (badge) {
            badge.remove();
        }

        const listContainer = document.getElementById("systemNotifList");
        if (!list.length) {
            listContainer.innerHTML = `<div class="notif-empty">Chưa có thông báo thay đổi nào.</div>`;
            return;
        }

        listContainer.innerHTML = list.map(item => `
            <div class="notif-item ${item.unread ? "unread" : ""}" data-id="${item.id}">
                <div class="notif-item-top">
                    <span class="notif-item-title">${item.title}</span>
                    <span class="notif-item-time">${item.time}</span>
                </div>
                <div class="notif-item-desc">${item.desc}</div>
            </div>
        `).join("");

        listContainer.querySelectorAll(".notif-item").forEach(el => {
            el.addEventListener("click", function () {
                const id = Number(this.getAttribute("data-id"));
                const updated = getNotifications().map(n => n.id === id ? { ...n, unread: false } : n);
                saveNotifications(updated);
                renderNotifications();
            });
        });
    }

    window.pushSystemNotification = function (title, desc) {
        const list = getNotifications();
        list.unshift({
            id: Date.now(),
            title: title,
            desc: desc,
            time: formatNowTime(),
            unread: true
        });
        saveNotifications(list.slice(0, 25));
        renderNotifications();
    };

    const pageTitle = document.querySelector(".page-title-group h1")?.textContent.trim() || "Hệ thống";

    document.addEventListener("submit", function (e) {
        const form = e.target;
        const modalTitle = form.closest(".modal-box")?.querySelector(".card-title")?.textContent.trim();
        window.pushSystemNotification(
            modalTitle || `Cập nhật tại ${pageTitle}`,
            `Dữ liệu vừa được lưu thành công trên màn hình ${pageTitle}.`
        );
    }, true);

    document.addEventListener("click", function (e) {
        const btn = e.target.closest("button");
        if (!btn) return;
        const label = btn.textContent.trim();
        const triggerKeywords = [
            "Duyệt", "Từ chối", "Duyệt xuất", "Lưu giá mới",
            "Sao lưu ngay", "Phục hồi từ bản đã chọn",
            "Gửi duyệt", "Thanh toán", "Tạo phiếu"
        ];
        if (triggerKeywords.some(kw => label.includes(kw))) {
            setTimeout(() => {
                window.pushSystemNotification(
                    `Thao tác: ${label}`,
                    `Vừa thực hiện "${label}" tại mục ${pageTitle}.`
                );
            }, 80);
        }
    }, true);

    // ================= 4. HƯỚNG DẪN THEO TỪNG MÀN HÌNH (NÚT DẤU ?) =================
    const helpBtn = document.querySelector('.header-actions .icon-btn[title="Trợ giúp"]');
    let helpPopover = null;

    const helpGuidesByPage = {
        "nguoidung.html": [
            "Tạo, chỉnh sửa thông tin nhân viên và phân quyền theo chi nhánh/kho.",
            "Tài khoản nhập sai mật khẩu quá 5 lần sẽ tự động chuyển sang trạng thái Đã khóa.",
            "Dùng nút Mở khóa để khôi phục quyền truy cập cho nhân viên."
        ],
        "giaban.html": [
            "Chọn sản phẩm, nhập giá bán mới và ngày bắt đầu có hiệu lực.",
            "Mỗi lần lưu giá mới sẽ tự động đóng mốc giá cũ và lưu vết lịch sử người đặt."
        ],
        "sanpham.html": [
            "Thêm mới, chỉnh sửa thông tin hoặc tạm khóa ngừng kinh doanh sản phẩm.",
            "Không xóa vĩnh viễn các mã SKU đã phát sinh hóa đơn hoặc phiếu kho."
        ],
        "chinhanhkho.html": [
            "Quản lý danh sách chi nhánh toàn hệ thống.",
            "Chọn một chi nhánh ở Bước 1 để xem danh sách các kho trực thuộc bên dưới."
        ],
        "baocaodoanhthuadmin.html": [
            "Tổng hợp doanh thu, số hóa đơn và tỷ trọng đóng góp của tất cả chi nhánh.",
            "Bấm Xuất Excel ở góc phải để tải bảng đối soát số liệu."
        ],
        "nhacungcap.html": [
            "Quản lý thông tin liên hệ và trạng thái hợp tác của nhà cung cấp.",
            "Chỉ các nhà cung cấp đang Hoạt động mới hiển thị khi lập phiếu nhập/trả hàng."
        ],
        "thamsohethong.html": [
            "Cấu hình các ngưỡng vận hành tự động của toàn hệ thống.",
            "Mọi thay đổi giá trị tham số đều được ghi lại trong Nhật ký hoạt động."
        ],
        "nhatkyhoatdong.html": [
            "Tra cứu lịch sử thêm, sửa, xóa và phê duyệt chứng từ theo thời gian.",
            "Dùng bộ lọc Bảng và Hành động để khoanh vùng nhanh bản ghi cần kiểm tra."
        ],
        "saoluuphuchoi.html": [
            "Sao lưu SQL Server (FULL / DIFF / LOG) sinh tệp .bak và .trn bằng database/backup/backup.sql.",
            "Phục hồi về thời điểm (STOPAT) sang DT02_KhoiPhuc theo hướng dẫn trong database/backup/restore.md."
        ],
        "duyetphieu.html": [
            "Kiểm tra và phê duyệt phiếu nhập, phiếu xuất, điều chuyển, kiểm kê.",
            "Nguyên tắc kiểm soát: Quản lý kho không tự duyệt phiếu do chính mình lập."
        ],
        "tonkhovagiatri.html": [
            "Báo cáo tồn kho hiển thị theo SỐ LƯỢNG từ vw_TonKhoChiTiet (không dùng giá vốn bình quân).",
            "Các mã có tồn dưới ngưỡng NGUONG_CANH_BAO_TON (mặc định 10) được cảnh báo Sắp hết."
        ],
        "duyetkiemke.html": [
            "Bấm chọn từng phiếu kiểm kê bên trái để xem chi tiết chênh lệch sổ sách và thực tế.",
            "Khi bấm Duyệt, hệ thống tự động ghi giao dịch KIEM_KE để cân bằng sổ tồn."
        ],
        "dieuchuyenkhoql.html": [
            "Quy trình 2 bước: Quản lý kho xuất duyệt xuất hàng → Quản lý kho nhận xác nhận đã nhận.",
            "Dùng các thẻ tab phía trên để lọc phiếu theo trạng thái vận chuyển."
        ],
        "lichsugiaodich.html": [
            "Sổ cái ghi nhận mọi biến động tăng/giảm tồn kho theo từng chứng từ.",
            "Dữ liệu lịch sử chỉ được xem và xuất báo cáo, không cho phép sửa hoặc xóa."
        ],
        "baocaodoanhthu.html": [
            "Theo dõi doanh thu, số lượng hóa đơn và tỷ trọng từng kho thuộc Chi nhánh Hà Nội.",
            "Dùng bộ lọc kho trên thanh tiêu đề để xem riêng số liệu của từng kho."
        ]
    };

    if (helpBtn) {
        const guideBullets = helpGuidesByPage[currentFile] || [
            `Bạn đang thao tác trên màn hình ${pageTitle}.`,
            "Sử dụng thanh tìm kiếm bên trái để chuyển nhanh giữa các chức năng.",
            "Mọi thay đổi dữ liệu sẽ được ghi nhận vào chuông Thông báo góc phải."
        ];

        helpPopover = document.createElement("div");
        helpPopover.className = "help-popover";
        helpPopover.id = "systemHelpPopover";
        helpPopover.innerHTML = `
            <div class="help-popover-header">
                <span class="help-popover-title">Hướng dẫn · ${pageTitle}</span>
                <button type="button" class="modal-close" id="btnCloseHelpPopover" style="font-size: 16px;">&times;</button>
            </div>
            <div class="help-popover-body">
                <div>
                    <div class="help-section-label">Quy tắc & Thao tác</div>
                    <ul class="help-rules-list">
                        ${guideBullets.map(text => `<li>${text}</li>`).join("")}
                    </ul>
                </div>
                <div>
                    <div class="help-section-label">Phím tắt nhanh</div>
                    <div class="help-shortcut-row">
                        <span>Tìm kiếm nhanh</span>
                        <span class="kbd-key">Ctrl + K</span>
                    </div>
                    <div class="help-shortcut-row">
                        <span>Đóng cửa sổ / hướng dẫn</span>
                        <span class="kbd-key">Esc</span>
                    </div>
                </div>
            </div>
        `;
        document.body.appendChild(helpPopover);

        helpBtn.addEventListener("click", function (e) {
            e.stopPropagation();
            if (popover) popover.classList.remove("open");
            helpPopover.classList.toggle("open");
        });

        helpPopover.addEventListener("click", function (e) {
            e.stopPropagation();
        });

        document.getElementById("btnCloseHelpPopover").addEventListener("click", function () {
            helpPopover.classList.remove("open");
        });
    }

    document.addEventListener("click", function () {
        if (popover) popover.classList.remove("open");
        if (helpPopover) helpPopover.classList.remove("open");
    });

    // ================= 5. PHÍM TẮT & ĐĂNG XUẤT =================
    const sidebarSearch = document.getElementById("sidebarSearchInput");
    document.addEventListener("keydown", function (e) {
        if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") {
            e.preventDefault();
            if (sidebarSearch) sidebarSearch.focus();
        }
        if (e.key === "Escape") {
            if (popover) popover.classList.remove("open");
            if (helpPopover) helpPopover.classList.remove("open");
            document.querySelectorAll(".modal-backdrop.open").forEach(m => m.classList.remove("open"));
        }
    });

    const logoutBtn = document.getElementById("logoutBtn");
    if (logoutBtn) {
        logoutBtn.addEventListener("click", function () {
            if (confirm("Bạn muốn đăng xuất hoặc chuyển sang tài khoản vai trò khác?")) {
                sessionStorage.removeItem("bhk_seasonal_welcome_shown");
                localStorage.removeItem(ROLE_KEY);
                if (window.DT02 && typeof window.DT02.logout === "function") {
                    window.DT02.logout();
                } else {
                    window.location.href = "/login.html";
                }
            }
        });
    }

    // Đồng bộ thông tin người dùng thật từ Spring Security (/api/auth/me) nếu đang chạy qua Spring Boot
    if (window.DT02 && currentFile !== "login.html") {
        const DB_ROLE_MAP = {
            QUAN_TRI: "admin",
            QL_CHI_NHANH: "branch_manager",
            QL_KHO: "warehouse_manager",
            NV_KHO: "warehouse_staff",
            NV_BAN_HANG: "sales_staff"
        };
        DT02.me().then(info => {
            if (!info || !info.user || !info.user.MaVaiTro) return;
            const mapped = DB_ROLE_MAP[info.user.MaVaiTro];
            if (mapped) {
                window.__allowRoleChange = true;
                localStorage.setItem(ROLE_KEY, mapped);
            }
            const nameEl = document.getElementById("sidebarUserName") || document.querySelector(".user-name");
            const roleEl = document.getElementById("sidebarUserRole") || document.querySelector(".user-role");
            if (nameEl && info.user.HoTen) nameEl.textContent = info.user.HoTen;
            if (roleEl) {
                const khos = (info.warehouses || []).map(w => w.MaKho).join(", ");
                roleEl.textContent = info.user.TenDangNhap + (khos ? ` · ${khos}` : "");
            }
        }).catch(() => {});
    }

    renderNotifications();
});

// ================= 6. TỰ ĐỘNG KÍCH HOẠT TÌM KIẾM CHO MỌI Ô LỌC BẢNG =================
(function initGlobalTableSearch() {
    function normalizeText(str) {
        return (str || "")
            .toLowerCase()
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/đ/g, "d")
            .trim();
    }

    function parseVNDate(ddmmyyyy) {
        const parts = (ddmmyyyy || "").trim().split("/");
        if (parts.length !== 3) return null;
        return `${parts[2]}-${parts[1].padStart(2, "0")}-${parts[0].padStart(2, "0")}`;
    }

    function runFilter(inputEl) {
        if (inputEl.closest(".sidebar")) return;

        const container = inputEl.closest(".main-content") || document.body;
        const table = container.querySelector(".data-table") || container.querySelector("table");
        const tbody = table?.querySelector("tbody");
        if (!tbody) return;

        const keyword = normalizeText(inputEl.value);
        const dateInput = container.querySelector('input[type="date"]');
        const selectedDate = dateInput?.value || "";

        const rows = Array.from(tbody.querySelectorAll("tr")).filter(r => !r.dataset.emptyRow);
        let visibleCount = 0;

        rows.forEach(row => {
            const cells = row.querySelectorAll("td");
            const rowText = normalizeText(row.textContent);
            const matchText = !keyword || rowText.includes(keyword);

            let matchDate = true;
            if (selectedDate && cells.length >= 5) {
                const effDate = parseVNDate(cells[4]?.textContent);
                if (effDate) matchDate = effDate <= selectedDate;
            }

            if (matchText && matchDate) {
                row.style.display = "";
                visibleCount++;
            } else {
                row.style.display = "none";
            }
        });

        let emptyRow = tbody.querySelector("tr[data-empty-row='1']");
        if (visibleCount === 0) {
            if (!emptyRow) {
                const colSpan = table.querySelectorAll("thead th").length || 5;
                emptyRow = document.createElement("tr");
                emptyRow.dataset.emptyRow = "1";
                emptyRow.innerHTML = `<td colspan="${colSpan}" style="text-align:center;padding:20px;color:#64748b;">Không tìm thấy dữ liệu phù hợp.</td>`;
                tbody.appendChild(emptyRow);
            }
        } else if (emptyRow) {
            emptyRow.remove();
        }
    }

    document.addEventListener("input", function (e) {
        const input = e.target;
        if (input && input.matches('input[type="text"], input[type="search"], input:not([type])')) {
            runFilter(input);
        }
    });

    document.addEventListener("change", function (e) {
        const el = e.target;
        if (el && el.matches('input[type="date"]')) {
            const container = el.closest(".main-content") || document.body;
            const searchBox = container.querySelector('input[placeholder*="Tìm"]');
            if (searchBox) runFilter(searchBox);
        }
    });
})();

// ================= 7. KHÓA & GIỮ NGUYÊN VAI TRÒ ĐANG ĐĂNG NHẬP =================
(function lockCurrentUserRole() {
    const ROLE_KEY = "bhk_current_role_v1";
    const activeRole = localStorage.getItem(ROLE_KEY);
    if (!activeRole) return;

    const originalSetItem = localStorage.setItem.bind(localStorage);
    localStorage.setItem = function (key, value) {
        if (key === ROLE_KEY && value !== activeRole && !window.__allowRoleChange) {
            return;
        }
        return originalSetItem(key, value);
    };

    document.addEventListener("click", function (e) {
        const trigger = e.target.closest("a, button");
        if (!trigger) return;
        const txt = trigger.textContent.trim().toLowerCase();
        if (txt.includes("đăng xuất") || trigger.getAttribute("href")?.includes("login.html") || trigger.dataset.switchRole) {
            window.__allowRoleChange = true;
        }
    }, true);
})();

// ================= 8. BẢNG CHÀO THEO MÙA (HIỆN 4 GIÂY KHI ĐĂNG NHẬP) =================
(function initSeasonalWelcome() {
    const SESSION_KEY = "bhk_seasonal_welcome_shown";
    const DURATION_MS = 4000;

    document.addEventListener("click", function (e) {
        const trigger = e.target.closest("#logoutBtn, a[href*='login.html']");
        if (trigger) {
            sessionStorage.removeItem(SESSION_KEY);
        }
    }, true);

    const currentFile = window.location.pathname.split("/").pop() || "";
    if (currentFile === "login.html" || sessionStorage.getItem(SESSION_KEY) === "1") return;
    sessionStorage.setItem(SESSION_KEY, "1");

    function getSeasonalTheme() {
        const now = new Date();
        const m = now.getMonth() + 1;
        const d = now.getDate();

        if (m === 12) {
            return {
                badge: "GIÁNG SINH AN LÀNH",
                icon: "🎄",
                title: "Merry Christmas!",
                subtitle: "Chúc bạn một ngày làm việc ấm áp và hiệu quả.",
                bgGradient: "linear-gradient(135deg, #0f172a 0%, #1e293b 55%, #14532d 100%)",
                decor: "❄️ ✨ 🎁",
                progressColor: "linear-gradient(90deg, #ef4444, #22c55e, #facc15)"
            };
        }
        if (m === 1 || m === 2) {
            return {
                badge: "CHÚC MỪNG NĂM MỚI",
                icon: "🧧",
                title: "An Khang Thịnh Vượng!",
                subtitle: "Khởi đầu năm mới thật suôn sẻ và bứt phá.",
                bgGradient: "linear-gradient(135deg, #7f1d1d 0%, #991b1b 60%, #b45309 100%)",
                decor: "🌸 🏮 ✨",
                progressColor: "linear-gradient(90deg, #facc15, #fb923c)"
            };
        }
        if ((m === 4 && d >= 28) || (m === 5 && d <= 2)) {
            return {
                badge: "NGÀY LỄ 30/4 - 1/5",
                icon: "🇻🇳",
                title: "Chào mừng ngày lễ lớn!",
                subtitle: "Chúc bạn một kỳ nghỉ vui vẻ và tràn đầy năng lượng.",
                bgGradient: "linear-gradient(135deg, #991b1b 0%, #1e293b 100%)",
                decor: "⭐ ✨ 🎉",
                progressColor: "linear-gradient(90deg, #ef4444, #facc15)"
            };
        }
        return {
            badge: "BÁN HÀNG & KHO ĐA CHI NHÁNH",
            icon: "👋",
            title: "Chào mừng trở lại!",
            subtitle: "Đang chuẩn bị không gian làm việc cho bạn...",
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
                transform: translateY(14px) scale(0.96);
                transition: transform 0.35s cubic-bezier(0.22, 1, 0.36, 1);
            }
            .sw-overlay.show .sw-card { transform: translateY(0) scale(1); }
            .sw-badge {
                display: inline-block;
                font-size: 10.5px;
                font-weight: 700;
                letter-spacing: 0.08em;
                padding: 4px 10px;
                border-radius: 999px;
                background: rgba(255, 255, 255, 0.14);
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
            .sw-title { font-size: 21px; font-weight: 700; margin: 0 0 6px; color: #fff; }
            .sw-sub { font-size: 13px; color: rgba(241, 245, 249, 0.85); margin: 0 0 18px; line-height: 1.45; }
            .sw-decor { font-size: 14px; letter-spacing: 6px; margin-bottom: 16px; opacity: 0.9; }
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
            .sw-skip-btn:hover { background: rgba(255, 255, 255, 0.14); }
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

// ================= 9. HỘP THƯ HỖ TRỢ NỔI CHIIKAWA (GÓC DƯỚI PHẢI) =================
(function initFloatingSupportBox() {
    const currentFile = window.location.pathname.split("/").pop() || "";
    if (currentFile === "login.html") return;

    const MASCOT_IMG = "/images/chiikawa.gif";

    const style = document.createElement("style");
    style.textContent = `
        .fsb-widget {
            position: fixed;
            right: 20px;
            bottom: 18px;
            z-index: 9999;
            font-family: system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
        }
        .fsb-toggle-btn {
            width: 72px;
            height: 72px;
            border: none;
            background: transparent;
            cursor: pointer;
            padding: 0;
            display: flex;
            align-items: center;
            justify-content: center;
            transition: transform 0.2s ease;
            filter: drop-shadow(0 6px 12px rgba(15, 23, 42, 0.22));
        }
        .fsb-toggle-btn:hover {
            transform: translateY(-4px) scale(1.06);
        }
        .fsb-toggle-btn img {
            width: 100%;
            height: 100%;
            object-fit: contain;
        }
        .fsb-box {
            position: absolute;
            right: 0;
            bottom: 80px;
            width: 290px;
            background: #ffffff;
            border-radius: 16px;
            box-shadow: 0 18px 40px rgba(15, 23, 42, 0.22);
            border: 1px solid #e2e8f0;
            overflow: hidden;
            opacity: 0;
            transform: translateY(12px) scale(0.96);
            pointer-events: none;
            transition: all 0.25s ease;
        }
        .fsb-box.open {
            opacity: 1;
            transform: translateY(0) scale(1);
            pointer-events: auto;
        }
        .fsb-header {
            background: linear-gradient(135deg, #16a34a 0%, #22c55e 100%);
            color: #ffffff;
            padding: 14px 16px;
            display: flex;
            align-items: center;
            justify-content: space-between;
        }
        .fsb-header-info {
            display: flex;
            align-items: center;
            gap: 10px;
        }
        .fsb-header-info img {
            width: 38px;
            height: 38px;
            border-radius: 50%;
            object-fit: contain;
            background: #fff;
            padding: 2px;
        }
        .fsb-header-title { font-size: 14px; font-weight: 700; margin: 0; }
        .fsb-header-sub { font-size: 11px; opacity: 0.9; margin: 0; }
        .fsb-close {
            background: transparent;
            border: none;
            color: #fff;
            font-size: 20px;
            cursor: pointer;
            line-height: 1;
        }
        .fsb-body { padding: 14px 16px; text-align: center; }
        .fsb-body p { font-size: 13px; color: #334155; margin: 0 0 12px; }
        .fsb-actions { display: flex; flex-direction: column; gap: 8px; }
        .fsb-link {
            display: block;
            padding: 9px 12px;
            border-radius: 10px;
            text-decoration: none;
            font-size: 13px;
            font-weight: 600;
            color: #fff;
            background: #16a34a;
            transition: opacity 0.2s;
        }
        .fsb-link:hover { opacity: 0.9; }
        .fsb-link.zalo { background: #0068ff; }
        .fsb-link.email { background: #334155; }
    `;
    document.head.appendChild(style);

    const widget = document.createElement("div");
    widget.className = "fsb-widget";
    widget.innerHTML = `
        <div class="fsb-box" id="fsbBox">
            <div class="fsb-header">
                <div class="fsb-header-info">
                    <img src="${MASCOT_IMG}" alt="Hỗ trợ" onerror="this.style.display='none'">
                    <div>
                        <div class="fsb-header-title">Hộp thư hỗ trợ</div>
                        <div class="fsb-header-sub">Bán hàng & Kho</div>
                    </div>
                </div>
                <button type="button" class="fsb-close" id="fsbClose">&times;</button>
            </div>
            <div class="fsb-body">
                <p>Chào bạn, cần hỗ trợ kỹ thuật hoặc gửi phản hồi?</p>
                <div class="fsb-actions">
                    <a href="tel:0123456789" class="fsb-link">📞 Gọi hỗ trợ</a>
                    <a href="https://zalo.me" target="_blank" class="fsb-link zalo">💬 Nhắn qua Zalo</a>
                    <a href="mailto:admin@bhk.local" class="fsb-link email">✉️ Gửi Email</a>
                </div>
            </div>
        </div>
        <button type="button" class="fsb-toggle-btn" id="fsbToggle" title="Hộp thư hỗ trợ">
            <img src="${MASCOT_IMG}" alt="Chiikawa" onerror="this.parentElement.textContent='💬'">
        </button>
    `;
    document.body.appendChild(widget);

    const box = widget.querySelector("#fsbBox");
    widget.querySelector("#fsbToggle").addEventListener("click", (e) => {
        e.stopPropagation();
        box.classList.toggle("open");
    });
    widget.querySelector("#fsbClose").addEventListener("click", () => {
        box.classList.remove("open");
    });
    document.addEventListener("click", (e) => {
        if (!widget.contains(e.target)) box.classList.remove("open");
    });
})();
