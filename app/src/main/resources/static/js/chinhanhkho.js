document.addEventListener("DOMContentLoaded", function () {
    const warehousesByBranch = {
        "CN01": [
            { code: "KHO01", name: "Kho Hà Nội 1", address: "12 Trần Phú, Hà Đông, Hà Nội" },
            { code: "KHO02", name: "Kho Hà Nội 2", address: "88 Cầu Giấy, Hà Nội" }
        ],
        "CN02": [
            { code: "KHO03", name: "Kho Đà Nẵng 1", address: "45 Lê Duẩn, Hải Châu, Đà Nẵng" }
        ]
    };

    const selectBranch = document.getElementById("selectBranchStep");
    const emptyHint = document.getElementById("warehouseEmptyHint");
    const warehousesCard = document.getElementById("warehousesCard");
    const warehousesTitle = document.getElementById("warehousesCardTitle");
    const warehousesTbody = document.querySelector("#warehousesTable tbody");

    const branchesTbody = document.querySelector("#branchesTable tbody");
    const modal = document.getElementById("branchModal");
    const modalTitle = document.getElementById("branchModalTitle");
    const branchForm = document.getElementById("branchForm");
    const codeInput = document.getElementById("branchCodeInput");
    const nameInput = document.getElementById("branchNameInput");
    const addressInput = document.getElementById("branchAddressInput");

    let editingRow = null;

    selectBranch.addEventListener("change", function () {
        const code = this.value;
        if (!code) {
            emptyHint.style.display = "block";
            warehousesCard.style.display = "none";
            return;
        }

        emptyHint.style.display = "none";
        warehousesCard.style.display = "block";
        warehousesTitle.textContent = `Danh sách kho – ${this.options[this.selectedIndex].text}`;

        const list = warehousesByBranch[code] || [];
        warehousesTbody.innerHTML = list.length
            ? list.map(w => `
                <tr>
                    <td class="fw-medium">${w.code}</td>
                    <td>${w.name}</td>
                    <td>${w.address}</td>
                    <td><span class="badge badge-success">Hoạt động</span></td>
                </tr>
            `).join("")
            : `<tr><td colspan="4" class="text-muted">Chi nhánh này chưa có kho trực thuộc.</td></tr>`;
    });

    function openModal(row = null) {
        editingRow = row;
        if (row) {
            modalTitle.textContent = `Sửa chi nhánh ${row.cells[0].textContent}`;
            codeInput.value = row.cells[0].textContent;
            codeInput.readOnly = true;
            nameInput.value = row.cells[1].textContent;
            addressInput.value = row.cells[2].textContent;
        } else {
            modalTitle.textContent = "Thêm chi nhánh";
            codeInput.readOnly = false;
            branchForm.reset();
        }
        modal.classList.add("open");
    }

    function closeModal() {
        modal.classList.remove("open");
        editingRow = null;
    }

    document.getElementById("btnOpenAddBranch").addEventListener("click", () => openModal(null));
    document.getElementById("btnCloseBranchModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelBranchModal").addEventListener("click", closeModal);

    branchesTbody.addEventListener("click", function (e) {
        if (e.target.classList.contains("btn-edit-branch")) {
            openModal(e.target.closest("tr"));
        }
    });

    branchForm.addEventListener("submit", function (e) {
        e.preventDefault();
        const code = codeInput.value.trim().toUpperCase();
        const name = nameInput.value.trim();
        const address = addressInput.value.trim();

        if (editingRow) {
            editingRow.cells[1].textContent = name;
            editingRow.cells[2].textContent = address;
        } else {
            const newRow = document.createElement("tr");
            newRow.setAttribute("data-branch", code);
            newRow.innerHTML = `
                <td class="fw-medium">${code}</td>
                <td>${name}</td>
                <td>${address}</td>
                <td><span class="badge badge-success">Hoạt động</span></td>
                <td class="text-right">
                    <a href="javascript:void(0)" class="link-action btn-edit-branch">Sửa</a>
                </td>
            `;
            branchesTbody.appendChild(newRow);

            const opt = document.createElement("option");
            opt.value = code;
            opt.textContent = `${code} – ${name}`;
            selectBranch.appendChild(opt);
        }
        closeModal();
    });
});
// ================= CHI NHÁNH GOM THEO TỈNH / THÀNH PHỐ & XEM KHO TRỰC THUỘC =================
(function initBranchesByProvinceView() {
    const BRANCHES_KEY = "bhk_branches_data_v1";
    const mainContent = document.querySelector(".main-content") || document.body;

    // 1. Dữ liệu mặc định các chi nhánh theo Tỉnh/Thành phố & Kho trực thuộc
    const DEFAULT_BRANCHES = [
        {
            code: "CN01",
            name: "Chi nhánh Hà Nội",
            province: "Hà Nội",
            address: "12 Trần Phú, Hà Nội",
            status: "Hoạt động",
            warehouses: [
                { code: "KHO-HN1", name: "Kho Hà Nội 1", address: "12 Trần Phú, Hà Đông, Hà Nội", manager: "Trần Thị B", status: "Hoạt động" },
                { code: "KHO-HN2", name: "Kho Hà Nội 2", address: "88 Giải Phóng, Hai Bà Trưng, Hà Nội", manager: "Trần Thị B", status: "Hoạt động" }
            ]
        },
        {
            code: "CN02",
            name: "Chi nhánh Đà Nẵng",
            province: "Đà Nẵng",
            address: "45 Lê Duẩn, Đà Nẵng",
            status: "Hoạt động",
            warehouses: [
                { code: "KHO-DN1", name: "Kho Đà Nẵng 1", address: "45 Lê Duẩn, Hải Châu, Đà Nẵng", manager: "Đặng Khoa", status: "Hoạt động" }
            ]
        }
    ];

    function getBranches() {
        try {
            const saved = JSON.parse(localStorage.getItem(BRANCHES_KEY));
            return Array.isArray(saved) && saved.length > 0 ? saved : DEFAULT_BRANCHES;
        } catch (e) {
            return DEFAULT_BRANCHES;
        }
    }

    function saveBranches(list) {
        localStorage.setItem(BRANCHES_KEY, JSON.stringify(list));
    }

    // 2. Ẩn card "Bước 1: Chọn chi nhánh" & dòng chữ "Chọn chi nhánh để xem các kho." cũ
    document.querySelectorAll(".card, div, section").forEach(el => {
        const heading = el.querySelector("h2, h3, .card-title");
        if (heading && heading.textContent.trim().includes("Bước 1: Chọn chi nhánh")) {
            el.style.display = "none";
        }
    });
    document.querySelectorAll("p, div, span").forEach(el => {
        if (el.children.length === 0 && el.textContent.trim() === "Chọn chi nhánh để xem các kho.") {
            el.style.display = "none";
        }
    });

    // Cập nhật phụ đề dưới tiêu đề "Chi nhánh và kho"
    const subTitle = Array.from(document.querySelectorAll("p, div")).find(
        el => el.children.length === 0 && el.textContent.trim().includes("Chọn chi nhánh trước")
    );
    if (subTitle) {
        subTitle.textContent = "Quản lý danh sách chi nhánh theo tỉnh/thành phố và hệ thống kho trực thuộc";
    }

    // 3. Chèn CSS giao diện nhóm Tỉnh/Thành phố + Nút Sửa đóng khung
    if (!document.getElementById("provinceBranchStyles")) {
        const style = document.createElement("style");
        style.id = "provinceBranchStyles";
        style.textContent = `
            .province-group-wrap {
                margin-top: 18px;
                padding-top: 16px;
                border-top: 1px solid var(--border-color, #e2e8f0);
            }
            .province-group-header {
                display: flex;
                align-items: center;
                justify-content: space-between;
                margin-bottom: 12px;
                flex-wrap: wrap;
                gap: 8px;
            }
            .province-group-title {
                font-size: 13.5px;
                font-weight: 700;
                color: var(--text-primary, #0f172a);
            }
            .province-grid {
                display: grid;
                grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
                gap: 12px;
            }
            .province-card {
                border: 1px solid var(--border-color, #e2e8f0);
                border-radius: 10px;
                padding: 13px 15px;
                background: var(--bg-subtle, #f8fafc);
            }
            body.dark-mode .province-card {
                background: rgba(30, 41, 59, 0.55);
                border-color: #334155;
            }
            .province-card-top {
                display: flex;
                align-items: center;
                justify-content: space-between;
                margin-bottom: 8px;
                padding-bottom: 7px;
                border-bottom: 1px dashed var(--border-color, #cbd5e1);
            }
            .province-name {
                font-size: 13.5px;
                font-weight: 700;
                color: #1d4ed8;
            }
            body.dark-mode .province-name { color: #60a5fa; }
            .province-count {
                font-size: 11.5px;
                font-weight: 600;
                padding: 2px 8px;
                border-radius: 999px;
                background: #dbeafe;
                color: #1e40af;
            }
            .province-branch-item {
                display: flex;
                align-items: flex-start;
                justify-content: space-between;
                gap: 8px;
                padding: 7px 9px;
                border-radius: 8px;
                cursor: pointer;
                transition: background 0.15s ease;
            }
            .province-branch-item:hover {
                background: rgba(37, 99, 235, 0.08);
            }
            .province-branch-item.active {
                background: rgba(37, 99, 235, 0.14);
                outline: 1px solid rgba(37, 99, 235, 0.4);
            }
            .tbl-btn-edit-box {
                display: inline-flex;
                align-items: center;
                padding: 4px 10px;
                font-size: 12px;
                font-weight: 600;
                border-radius: 6px;
                background: #f8fafc;
                color: #334155;
                border: 1px solid #cbd5e1;
                cursor: pointer;
            }
            .tbl-btn-edit-box:hover { background: #e2e8f0; color: #0f172a; }
            body.dark-mode .tbl-btn-edit-box {
                background: #1e293b;
                color: #e2e8f0;
                border-color: #334155;
            }
        `;
        document.head.appendChild(style);
    }

    // 4. Tìm card "Chi nhánh" hiện có để render lại bảng + khu vực "Chi nhánh theo tỉnh / thành phố"
    const branchCard = Array.from(document.querySelectorAll(".card")).find(
        c => c.querySelector(".card-title")?.textContent.trim() === "Chi nhánh"
    );
    if (!branchCard) return;

    let selectedBranchCode = getBranches()[0]?.code || "CN01";

    // Tạo container hiển thị danh sách Kho trực thuộc ngay dưới card Chi nhánh
    let warehouseSection = document.getElementById("branchWarehousesCard");
    if (!warehouseSection) {
        warehouseSection = document.createElement("div");
        warehouseSection.id = "branchWarehousesCard";
        warehouseSection.className = "card";
        warehouseSection.style.marginTop = "16px";
        branchCard.insertAdjacentElement("afterend", warehouseSection);
    }

    // Modal Sửa chi nhánh
    let editModal = document.getElementById("editBranchModal");
    if (!editModal) {
        editModal = document.createElement("div");
        editModal.id = "editBranchModal";
        editModal.className = "modal-backdrop";
        editModal.innerHTML = `
            <div class="modal-box" style="max-width: 430px; width: 92%;">
                <div class="modal-header" style="display:flex;justify-content:space-between;align-items:center;margin-bottom:14px;">
                    <div class="card-title" style="font-size:16px;">Sửa thông tin chi nhánh</div>
                    <button type="button" id="closeEditBranchBtn" style="font-size:20px;background:none;border:none;cursor:pointer;color:inherit;">&times;</button>
                </div>
                <form id="editBranchForm">
                    <div style="margin-bottom:12px;">
                        <label style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Mã chi nhánh</label>
                        <input type="text" id="editBranchCode" class="form-control" disabled style="opacity:0.75;">
                    </div>
                    <div style="margin-bottom:12px;">
                        <label style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Tên chi nhánh</label>
                        <input type="text" id="editBranchName" class="form-control" required>
                    </div>
                    <div style="margin-bottom:12px;">
                        <label style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Tỉnh / Thành phố</label>
                        <input type="text" id="editBranchProvince" class="form-control" placeholder="VD: Hà Nội, Đà Nẵng, TP. Hồ Chí Minh" required>
                    </div>
                    <div style="margin-bottom:16px;">
                        <label style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Địa chỉ chi tiết</label>
                        <input type="text" id="editBranchAddress" class="form-control" required>
                    </div>
                    <div class="modal-footer" style="display:flex;justify-content:flex-end;gap:8px;">
                        <button type="button" class="btn-outline" id="cancelEditBranchBtn">Hủy</button>
                        <button type="submit" class="btn-primary">Lưu thay đổi</button>
                    </div>
                </form>
            </div>
        `;
        document.body.appendChild(editModal);
    }

    const closeEditBranch = () => editModal.classList.remove("open");
    document.getElementById("closeEditBranchBtn").addEventListener("click", closeEditBranch);
    document.getElementById("cancelEditBranchBtn").addEventListener("click", closeEditBranch);
    editModal.addEventListener("click", e => { if (e.target === editModal) closeEditBranch(); });

    document.getElementById("editBranchForm").addEventListener("submit", function (e) {
        e.preventDefault();
        const code = document.getElementById("editBranchCode").value.trim();
        const list = getBranches();
        const item = list.find(b => b.code === code);
        if (item) {
            item.name = document.getElementById("editBranchName").value.trim();
            item.province = document.getElementById("editBranchProvince").value.trim();
            item.address = document.getElementById("editBranchAddress").value.trim();
            saveBranches(list);
            renderAll();
        }
        closeEditBranch();
    });

    function renderAll() {
        const branches = getBranches();
        const tbody = branchCard.querySelector("tbody");
        if (tbody) {
            tbody.innerHTML = branches.map(b => `
                <tr data-branch-code="${b.code}" style="cursor:pointer;${b.code === selectedBranchCode ? "background:rgba(37,99,235,0.06);" : ""}">
                    <td><strong>${b.code}</strong></td>
                    <td>${b.name}</td>
                    <td>${b.address}</td>
                    <td><span class="badge-pill" style="background:#dcfce7;color:#15803d;">${b.status}</span></td>
                    <td style="text-align:right;">
                        <button type="button" class="tbl-btn-edit-box" data-edit-branch="${b.code}">Sửa</button>
                    </td>
                </tr>
            `).join("");
        }

        // Gom nhóm theo Tỉnh / Thành phố ngay dưới bảng Chi nhánh
        const grouped = {};
        branches.forEach(b => {
            const prov = b.province || (b.address.split(",").pop() || "Khác").trim();
            if (!grouped[prov]) grouped[prov] = [];
            grouped[prov].push(b);
        });

        let provinceWrap = document.getElementById("provinceGroupSection");
        if (!provinceWrap) {
            provinceWrap = document.createElement("div");
            provinceWrap.id = "provinceGroupSection";
            provinceWrap.className = "province-group-wrap";
            branchCard.appendChild(provinceWrap);
        }

        provinceWrap.innerHTML = `
            <div class="province-group-header">
                <div class="province-group-title">Địa chỉ theo Tỉnh / Thành phố (bấm vào chi nhánh để xem kho trực thuộc)</div>
            </div>
            <div class="province-grid">
                ${Object.entries(grouped).map(([prov, items]) => `
                    <div class="province-card">
                        <div class="province-card-top">
                            <span class="province-name">${prov}</span>
                            <span class="province-count">${items.length} chi nhánh</span>
                        </div>
                        <div style="display:flex;flex-direction:column;gap:4px;">
                            ${items.map(b => `
                                <div class="province-branch-item ${b.code === selectedBranchCode ? "active" : ""}" data-select-branch="${b.code}">
                                    <div>
                                        <div style="font-size:13px;font-weight:600;">${b.name} <span style="font-size:11.5px;color:#64748b;">(${b.code})</span></div>
                                        <div style="font-size:12px;color:#64748b;margin-top:2px;">Địa chỉ: ${b.address}</div>
                                    </div>
                                    <span style="font-size:11.5px;font-weight:600;color:#2563eb;white-space:nowrap;">${(b.warehouses || []).length} kho &rarr;</span>
                                </div>
                            `).join("")}
                        </div>
                    </div>
                `).join("")}
            </div>
        `;

        // Render danh sách kho của chi nhánh đang chọn bên dưới
        const activeBranch = branches.find(b => b.code === selectedBranchCode) || branches[0];
        if (activeBranch) {
            const whList = activeBranch.warehouses || [];
            warehouseSection.innerHTML = `
                <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px;flex-wrap:wrap;gap:8px;">
                    <div>
                        <div class="card-title">Danh sách kho thuộc ${activeBranch.name} (${activeBranch.code})</div>
                        <div style="font-size:12.5px;color:#64748b;margin-top:2px;">Địa chỉ chi nhánh: ${activeBranch.address} · Tỉnh/TP: ${activeBranch.province}</div>
                    </div>
                </div>
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã kho</th>
                            <th>Tên kho</th>
                            <th>Địa chỉ kho</th>
                            <th>Phụ trách</th>
                            <th>Trạng thái</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${whList.length ? whList.map(w => `
                            <tr>
                                <td><strong>${w.code}</strong></td>
                                <td>${w.name}</td>
                                <td>${w.address}</td>
                                <td>${w.manager}</td>
                                <td><span class="badge-pill" style="background:#dcfce7;color:#15803d;">${w.status}</span></td>
                            </tr>
                        `).join("") : `<tr><td colspan="5" style="text-align:center;color:#64748b;padding:18px;">Chi nhánh này chưa có kho trực thuộc.</td></tr>`}
                    </tbody>
                </table>
            `;
        }
    }

    // Bắt sự kiện click chọn chi nhánh hoặc bấm nút Sửa
    branchCard.addEventListener("click", function (e) {
        const editBtn = e.target.closest("[data-edit-branch]");
        if (editBtn) {
            e.stopPropagation();
            const code = editBtn.getAttribute("data-edit-branch");
            const branch = getBranches().find(b => b.code === code);
            if (!branch) return;
            document.getElementById("editBranchCode").value = branch.code;
            document.getElementById("editBranchName").value = branch.name;
            document.getElementById("editBranchProvince").value = branch.province || "";
            document.getElementById("editBranchAddress").value = branch.address;
            editModal.classList.add("open");
            return;
        }

        const selectCard = e.target.closest("[data-select-branch]");
        const selectRow = e.target.closest("tr[data-branch-code]");
        const chosenCode = selectCard?.getAttribute("data-select-branch") || selectRow?.getAttribute("data-branch-code");
        if (chosenCode) {
            selectedBranchCode = chosenCode;
            renderAll();
        }
    });

    renderAll();
})();