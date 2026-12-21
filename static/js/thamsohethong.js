document.addEventListener("DOMContentLoaded", function () {
    const tableBody = document.querySelector("#paramsTable tbody");
    const modal = document.getElementById("paramModal");
    const paramForm = document.getElementById("paramForm");
    const keyInput = document.getElementById("paramKeyInput");
    const valueInput = document.getElementById("paramValueInput");
    const descInput = document.getElementById("paramDescInput");

    let editingRow = null;

    function closeModal() {
        modal.classList.remove("open");
        editingRow = null;
    }

    document.getElementById("btnCloseParamModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelParamModal").addEventListener("click", closeModal);

    tableBody.addEventListener("click", function (e) {
        if (e.target.classList.contains("btn-edit-param")) {
            editingRow = e.target.closest("tr");
            keyInput.value = editingRow.cells[0].textContent;
            valueInput.value = editingRow.cells[1].textContent.trim();
            descInput.value = editingRow.cells[2].textContent.trim();
            modal.classList.add("open");
        }
    });

    paramForm.addEventListener("submit", function (e) {
        e.preventDefault();
        if (editingRow) {
            const oldVal = editingRow.cells[1].textContent.trim();
            const newVal = valueInput.value.trim();
            editingRow.cells[1].textContent = newVal;
            editingRow.cells[2].textContent = descInput.value.trim();
            alert(`Đã cập nhật tham số ${keyInput.value}: ${oldVal} → ${newVal} (Đã ghi nhật ký hoạt động).`);
        }
        closeModal();
    });
});
// ================= THÊM NÚT "+ THÊM THAM SỐ" & ĐÓNG KHUNG NÚT "SỬA" THAM SỐ HỆ THỐNG =================
(function initSystemParamsFeatures() {
    const PARAMS_STORAGE_KEY = "bhk_system_params_v1";

    // Xác định đúng trang Tham số hệ thống (cột đầu tiên là "Tên tham số")
    const firstHeader = document.querySelector(".data-table thead th")?.textContent.trim();
    const tableBody = document.querySelector(".data-table tbody");
    if (!tableBody || firstHeader !== "Tên tham số") return;

    // 1. CSS đồng bộ nút bấm bo góc (hỗ trợ cả Light & Dark mode)
    if (!document.getElementById("sysParamActionStyles")) {
        const style = document.createElement("style");
        style.id = "sysParamActionStyles";
        style.textContent = `
            .tbl-btn-edit-param {
                display: inline-flex;
                align-items: center;
                padding: 5px 12px;
                font-size: 12px;
                font-weight: 600;
                border-radius: 6px;
                background: #f8fafc;
                color: #334155;
                border: 1px solid #cbd5e1;
                cursor: pointer;
                transition: all 0.15s ease;
                white-space: nowrap;
            }
            .tbl-btn-edit-param:hover {
                background: #e2e8f0;
                color: #0f172a;
            }
            body.dark-mode .tbl-btn-edit-param {
                background: #1e293b;
                color: #e2e8f0;
                border-color: #334155;
            }
            body.dark-mode .tbl-btn-edit-param:hover {
                background: #334155;
            }
        `;
        document.head.appendChild(style);
    }

    // 2. Chèn nút "+ Thêm tham số" vào góc phải trên cùng (cạnh nút chuông / ? / mặt trăng)
    const topRightActions =
        document.querySelector(".topbar-actions, .page-header-actions, .header-actions") ||
        document.querySelector(".main-content button[title*='Thông báo'], .main-content .notif-btn")?.parentElement;

    if (topRightActions && !document.getElementById("btnAddSystemParam")) {
        const addBtn = document.createElement("button");
        addBtn.type = "button";
        addBtn.id = "btnAddSystemParam";
        addBtn.className = "btn-primary";
        addBtn.style.cssText = "height: 36px; padding: 0 14px; font-size: 13px; font-weight: 600; white-space: nowrap;";
        addBtn.textContent = "Thêm tham số";
        topRightActions.appendChild(addBtn);
    }

    // 3. Tạo Modal dùng chung cho Thêm mới & Sửa tham số hệ thống
    let modal = document.getElementById("systemParamModal");
    if (!modal) {
        modal = document.createElement("div");
        modal.id = "systemParamModal";
        modal.className = "modal-backdrop";
        modal.innerHTML = `
            <div class="modal-box" style="max-width: 440px; width: 92%;">
                <div class="modal-header" style="display:flex;justify-content:space-between;align-items:center;margin-bottom:14px;">
                    <div class="card-title" id="sysParamModalTitle" style="font-size:16px;">Thêm tham số hệ thống</div>
                    <button type="button" id="closeSysParamModalBtn" style="font-size:20px;background:none;border:none;cursor:pointer;color:inherit;">&times;</button>
                </div>
                <form id="sysParamForm">
                    <div style="margin-bottom:12px;">
                        <label for="sysParamKeyInput" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Tên tham số (Mã cấu hình)</label>
                        <input type="text" id="sysParamKeyInput" class="form-control" placeholder="VD: THUE_VAT_MAC_DINH" required>
                        <div style="font-size:11.5px;color:#64748b;margin-top:4px;">Tự động chuẩn hóa IN_HOA_KHONG_DAU</div>
                    </div>
                    <div style="margin-bottom:12px;">
                        <label for="sysParamValueInput" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Giá trị</label>
                        <input type="text" id="sysParamValueInput" class="form-control" placeholder="VD: 10" required>
                    </div>
                    <div style="margin-bottom:16px;">
                        <label for="sysParamDescInput" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Mô tả</label>
                        <textarea id="sysParamDescInput" class="form-control" rows="2" placeholder="Nhập ý nghĩa hoặc phạm vi áp dụng của tham số..." required></textarea>
                    </div>
                    <div class="modal-footer" style="display:flex;justify-content:flex-end;gap:8px;">
                        <button type="button" class="btn-outline" id="cancelSysParamModalBtn">Hủy</button>
                        <button type="submit" class="btn-primary">Lưu tham số</button>
                    </div>
                </form>
            </div>
        `;
        document.body.appendChild(modal);
    }

    // 4. Đọc dữ liệu ban đầu từ HTML hoặc localStorage
    function readInitialFromDOM() {
        return Array.from(tableBody.querySelectorAll("tr")).map(row => {
            const cells = row.querySelectorAll("td");
            return {
                key: cells[0]?.textContent.trim() || "",
                value: cells[1]?.textContent.trim() || "",
                desc: cells[2]?.textContent.trim() || ""
            };
        }).filter(item => item.key);
    }

    const initialDOMParams = readInitialFromDOM();

    function getParams() {
        try {
            const saved = JSON.parse(localStorage.getItem(PARAMS_STORAGE_KEY));
            return Array.isArray(saved) && saved.length > 0 ? saved : initialDOMParams;
        } catch (e) {
            return initialDOMParams;
        }
    }

    function saveParams(list) {
        localStorage.setItem(PARAMS_STORAGE_KEY, JSON.stringify(list));
    }

    // 5. Render bảng tham số với nút "Sửa" đóng khung
    function renderParamsTable() {
        const params = getParams();
        tableBody.innerHTML = params.map(p => `
            <tr>
                <td><strong>${p.key}</strong></td>
                <td style="text-align:right;font-weight:600;">${p.value}</td>
                <td>${p.desc}</td>
                <td style="text-align:right;">
                    <button type="button" class="tbl-btn-edit-param" data-edit-param="${p.key}">Sửa</button>
                </td>
            </tr>
        `).join("");
    }

    let modalMode = "add"; // "add" | "edit"
    let editingKey = "";

    const keyInput = document.getElementById("sysParamKeyInput");
    const valInput = document.getElementById("sysParamValueInput");
    const descInput = document.getElementById("sysParamDescInput");
    const modalTitle = document.getElementById("sysParamModalTitle");

    const closeModal = () => modal.classList.remove("open");
    document.getElementById("closeSysParamModalBtn").addEventListener("click", closeModal);
    document.getElementById("cancelSysParamModalBtn").addEventListener("click", closeModal);
    modal.addEventListener("click", e => { if (e.target === modal) closeModal(); });

    // Mở popup Thêm tham số
    document.getElementById("btnAddSystemParam")?.addEventListener("click", function () {
        modalMode = "add";
        editingKey = "";
        modalTitle.textContent = "Thêm tham số hệ thống";
        keyInput.disabled = false;
        keyInput.style.opacity = "1";
        keyInput.value = "";
        valInput.value = "";
        descInput.value = "";
        modal.classList.add("open");
        setTimeout(() => keyInput.focus(), 40);
    });

    // Mở popup Sửa tham số
    tableBody.addEventListener("click", function (e) {
        const editBtn = e.target.closest("[data-edit-param]");
        if (!editBtn) return;

        e.preventDefault();
        e.stopImmediatePropagation();

        const targetKey = editBtn.getAttribute("data-edit-param");
        const item = getParams().find(p => p.key === targetKey);
        if (!item) return;

        modalMode = "edit";
        editingKey = item.key;
        modalTitle.textContent = "Sửa tham số hệ thống";
        keyInput.value = item.key;
        keyInput.disabled = true;
        keyInput.style.opacity = "0.75";
        valInput.value = item.value;
        descInput.value = item.desc;
        modal.classList.add("open");
        setTimeout(() => valInput.focus(), 40);
    });

    // Lưu khi bấm Submit
    document.getElementById("sysParamForm").addEventListener("submit", function (e) {
        e.preventDefault();
        const normalizedKey = keyInput.value
            .trim()
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/đ/g, "d").replace(/Đ/g, "D")
            .replace(/[^a-zA-Z0-9]+/g, "_")
            .replace(/^_+|_+$/g, "")
            .toUpperCase();
        const newVal = valInput.value.trim();
        const newDesc = descInput.value.trim();

        if (!normalizedKey || !newVal || !newDesc) return;

        const list = getParams();
        if (modalMode === "add") {
            if (list.some(p => p.key === normalizedKey)) {
                alert(`Tham số "${normalizedKey}" đã tồn tại!`);
                return;
            }
            list.push({ key: normalizedKey, value: newVal, desc: newDesc });
            saveParams(list);
            renderParamsTable();

            if (typeof window.pushSystemNotification === "function") {
                window.pushSystemNotification(`Thêm tham số: ${normalizedKey}`, `Giá trị: ${newVal} · ${newDesc}`);
            }
        } else {
            const target = list.find(p => p.key === editingKey);
            if (target) {
                const oldVal = target.value;
                target.value = newVal;
                target.desc = newDesc;
                saveParams(list);
                renderParamsTable();

                if (typeof window.pushSystemNotification === "function") {
                    window.pushSystemNotification(`Cập nhật tham số: ${editingKey}`, `Thay đổi giá trị từ "${oldVal}" thành "${newVal}".`);
                }
            }
        }

        closeModal();
    });

    renderParamsTable();
})();