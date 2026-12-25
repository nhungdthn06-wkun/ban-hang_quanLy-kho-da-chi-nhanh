document.addEventListener("DOMContentLoaded", function () {
    const BACKUP_LIST_KEY = "bhk_backup_snapshots_v1";

    // 1. CSS nút bấm bo góc đồng bộ hệ thống (hỗ trợ cả Light & Dark mode)
    if (!document.getElementById("backupActionBtnStyles")) {
        const style = document.createElement("style");
        style.id = "backupActionBtnStyles";
        style.textContent = `
            .tbl-action-group { display: inline-flex; align-items: center; justify-content: flex-end; gap: 6px; flex-wrap: nowrap; }
            .tbl-btn { padding: 5px 10px; font-size: 12px; font-weight: 600; border-radius: 6px; border: 1px solid transparent; cursor: pointer; white-space: nowrap; transition: all 0.15s ease; }
            .tbl-btn-dl { background: #eff6ff; color: #1d4ed8; border-color: #bfdbfe; }
            .tbl-btn-dl:hover { background: #dbeafe; }
            .tbl-btn-restore { background: #f0fdf4; color: #15803d; border-color: #bbf7d0; }
            .tbl-btn-restore:hover { background: #dcfce7; }
            .tbl-btn-del { background: #fef2f2; color: #dc2626; border-color: #fecaca; }
            .tbl-btn-del:hover { background: #fee2e2; }
            body.dark-mode .tbl-btn-dl { background: rgba(37, 99, 235, 0.18); color: #60a5fa; border-color: rgba(59, 130, 246, 0.35); }
            body.dark-mode .tbl-btn-restore { background: rgba(22, 163, 74, 0.18); color: #4ade80; border-color: rgba(74, 222, 128, 0.35); }
            body.dark-mode .tbl-btn-del { background: rgba(220, 38, 38, 0.18); color: #f87171; border-color: rgba(248, 113, 113, 0.35); }
        `;
        document.head.appendChild(style);
    }

    // 2. Gom toàn bộ dữ liệu hệ thống (bhk_*) hiện có trong localStorage
    function captureSystemData() {
        const snapshot = {};
        for (let i = 0; i < localStorage.length; i++) {
            const k = localStorage.key(i);
            if (k && k.startsWith("bhk_") && k !== BACKUP_LIST_KEY) {
                snapshot[k] = localStorage.getItem(k);
            }
        }
        return snapshot;
    }

    function getBackups() {
        try {
            const saved = JSON.parse(localStorage.getItem(BACKUP_LIST_KEY));
            if (Array.isArray(saved) && saved.length > 0) return saved;
        } catch (e) {}

        const initialData = captureSystemData();
        const defaultList = [{
            id: "BK-20261210-01",
            createdAt: "10/12/2026 08:30",
            creator: "Admin hệ thống",
            size: `${Math.max(2, Math.round(JSON.stringify(initialData).length / 1024))} KB`,
            payload: initialData
        }];
        localStorage.setItem(BACKUP_LIST_KEY, JSON.stringify(defaultList));
        return defaultList;
    }

    function saveBackups(list) {
        localStorage.setItem(BACKUP_LIST_KEY, JSON.stringify(list));
    }

    // 3. Tự tìm tbody của bảng lịch sử sao lưu (dù ID là gì)
    const tbody = document.getElementById("backupHistoryTbody") || document.querySelector(".data-table tbody");

    function renderBackupTable() {
        if (!tbody) return;
        const list = getBackups();
        const colCount = tbody.closest("table")?.querySelectorAll("thead th").length || 6;

        if (!list.length) {
            tbody.innerHTML = `<tr><td colspan="${colCount}" style="text-align:center;padding:20px;color:#64748b;">Chưa có bản sao lưu nào.</td></tr>`;
            return;
        }

        tbody.innerHTML = list.map(item => {
            if (colCount === 5) {
                return `
                    <tr>
                        <td><strong>${item.id}</strong></td>
                        <td>${item.createdAt}</td>
                        <td>${item.size}</td>
                        <td><span class="badge-pill" style="background:#dcfce7;color:#15803d;">Hoàn tất</span></td>
                        <td style="text-align:right;">
                            <div class="tbl-action-group">
                                <button type="button" class="tbl-btn tbl-btn-dl" data-bk-dl="${item.id}">Tải về</button>
                                <button type="button" class="tbl-btn tbl-btn-restore" data-bk-restore="${item.id}">Phục hồi</button>
                                <button type="button" class="tbl-btn tbl-btn-del" data-bk-del="${item.id}">Xóa</button>
                            </div>
                        </td>
                    </tr>
                `;
            }
            return `
                <tr>
                    <td><strong>${item.id}</strong></td>
                    <td>${item.createdAt}</td>
                    <td>${item.creator || "Admin hệ thống"}</td>
                    <td>${item.size}</td>
                    <td><span class="badge-pill" style="background:#dcfce7;color:#15803d;">Hoàn tất</span></td>
                    <td style="text-align:right;">
                        <div class="tbl-action-group">
                            <button type="button" class="tbl-btn tbl-btn-dl" data-bk-dl="${item.id}">Tải về</button>
                            <button type="button" class="tbl-btn tbl-btn-restore" data-bk-restore="${item.id}">Phục hồi</button>
                            <button type="button" class="tbl-btn tbl-btn-del" data-bk-del="${item.id}">Xóa</button>
                        </div>
                    </td>
                </tr>
            `;
        }).join("");
    }

    function createBackupNow() {
        const now = new Date();
        const pad = n => String(n).padStart(2, "0");
        const id = `BK-${now.getFullYear()}${pad(now.getMonth() + 1)}${pad(now.getDate())}-${pad(now.getHours())}${pad(now.getMinutes())}${pad(now.getSeconds())}`;
        const createdAt = `${pad(now.getDate())}/${pad(now.getMonth() + 1)}/${now.getFullYear()} ${pad(now.getHours())}:${pad(now.getMinutes())}`;
        const payload = captureSystemData();
        const size = `${Math.max(2, Math.round(JSON.stringify(payload).length / 1024))} KB`;

        const list = getBackups();
        list.unshift({ id, createdAt, creator: "Admin hệ thống", size, payload });
        saveBackups(list);
        renderBackupTable();

        if (typeof window.pushSystemNotification === "function") {
            window.pushSystemNotification(`Tạo bản sao lưu: ${id}`, `Đã sao lưu toàn bộ dữ liệu hệ thống (${size}).`);
        }
        alert(`Đã tạo bản sao lưu ${id} thành công!`);
    }

    // 4. Tạo sẵn input ẩn để chọn file .json phục hồi từ máy
    let hiddenFileInput = document.querySelector('input[type="file"]');
    if (!hiddenFileInput) {
        hiddenFileInput = document.createElement("input");
        hiddenFileInput.type = "file";
        hiddenFileInput.accept = ".json";
        hiddenFileInput.style.display = "none";
        document.body.appendChild(hiddenFileInput);
    }

    hiddenFileInput.addEventListener("change", function () {
        const file = this.files?.[0];
        if (!file) return;
        const reader = new FileReader();
        reader.onload = function (ev) {
            try {
                const parsed = JSON.parse(ev.target.result);
                const payload = parsed.payload || parsed;
                let restoredCount = 0;
                Object.entries(payload).forEach(([k, v]) => {
                    if (k.startsWith("bhk_") && typeof v === "string") {
                        localStorage.setItem(k, v);
                        restoredCount++;
                    }
                });
                if (restoredCount === 0) {
                    alert("Tệp không chứa dữ liệu sao lưu hợp lệ của hệ thống.");
                    return;
                }
                alert(`Đã phục hồi thành công dữ liệu từ tệp "${file.name}"!`);
                window.location.reload();
            } catch (err) {
                alert("Lỗi đọc tệp: Vui lòng chọn đúng tệp sao lưu định dạng .json.");
            }
        };
        reader.readAsText(file);
        this.value = "";
    });

    // 5. Bắt mọi nút bấm tạo sao lưu / chọn tệp phục hồi trên trang (bất kể ID/class cũ)
    document.addEventListener("click", function (e) {
        const btn = e.target.closest("button");
        if (!btn) return;
        const label = btn.textContent.trim().toLowerCase();

        // Nút tạo sao lưu
        if (label.includes("tạo bản sao lưu") || label.includes("sao lưu ngay") || label.includes("tạo sao lưu")) {
            e.preventDefault();
            e.stopImmediatePropagation();
            createBackupNow();
            return;
        }

        // Nút chọn tệp phục hồi
        if (label.includes("chọn tệp") || label.includes("tải lên") || label.includes("nhập tệp") || (label.includes("phục hồi") && !btn.hasAttribute("data-bk-restore"))) {
            e.preventDefault();
            e.stopImmediatePropagation();
            hiddenFileInput.click();
        }
    }, true);

    // 6. Xử lý các nút Tải về / Phục hồi / Xóa trong bảng lịch sử
    if (tbody) {
        tbody.addEventListener("click", function (e) {
            const dlBtn = e.target.closest("[data-bk-dl]");
            if (dlBtn) {
                const item = getBackups().find(b => b.id === dlBtn.getAttribute("data-bk-dl"));
                if (!item) return;
                const blob = new Blob([JSON.stringify(item, null, 2)], { type: "application/json" });
                const url = URL.createObjectURL(blob);
                const a = document.createElement("a");
                a.href = url;
                a.download = `${item.id}.json`;
                a.click();
                URL.revokeObjectURL(url);
                return;
            }

            const restoreBtn = e.target.closest("[data-bk-restore]");
            if (restoreBtn) {
                const item = getBackups().find(b => b.id === restoreBtn.getAttribute("data-bk-restore"));
                if (!item) return;
                if (!confirm(`Phục hồi dữ liệu về bản lưu "${item.id}" (${item.createdAt})?\nDữ liệu hiện tại sẽ được khôi phục về mốc này.`)) return;

                Object.entries(item.payload || {}).forEach(([k, v]) => localStorage.setItem(k, v));
                alert(`Đã phục hồi dữ liệu từ bản lưu ${item.id} thành công!`);
                window.location.reload();
                return;
            }

            const delBtn = e.target.closest("[data-bk-del]");
            if (delBtn) {
                const id = delBtn.getAttribute("data-bk-del");
                if (!confirm(`Bạn có chắc muốn xóa bản sao lưu "${id}"?`)) return;
                saveBackups(getBackups().filter(b => b.id !== id));
                renderBackupTable();
            }
        });
    }

    renderBackupTable();
});