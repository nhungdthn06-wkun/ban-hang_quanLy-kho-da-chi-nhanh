document.addEventListener("DOMContentLoaded", function () {
    const searchInput = document.getElementById("productSearchInput");
    const categoryFilter = document.getElementById("productCategoryFilter");
    const tableBody = document.querySelector("#productsTable tbody");

    const modal = document.getElementById("productModal");
    const modalTitle = document.getElementById("productModalTitle");
    const productForm = document.getElementById("productForm");
    const skuInput = document.getElementById("prodSkuInput");
    const nameInput = document.getElementById("prodNameInput");
    const categorySelect = document.getElementById("prodCategorySelect");
    const unitSelect = document.getElementById("prodUnitSelect");

    let editingRow = null;

    function filterProducts() {
        const keyword = searchInput.value.trim().toLowerCase();
        const selectedCat = categoryFilter.value;

        tableBody.querySelectorAll("tr").forEach(row => {
            const sku = row.cells[0].textContent.toLowerCase();
            const name = row.cells[1].textContent.toLowerCase();
            const cat = row.cells[2].textContent.trim();

            const matchText = sku.includes(keyword) || name.includes(keyword);
            const matchCat = selectedCat === "all" || cat === selectedCat;
            row.style.display = (matchText && matchCat) ? "" : "none";
        });
    }

    searchInput.addEventListener("input", filterProducts);
    categoryFilter.addEventListener("change", filterProducts);

    function openModal(row = null) {
        editingRow = row;
        if (row) {
            modalTitle.textContent = `Sửa sản phẩm ${row.cells[0].textContent}`;
            skuInput.value = row.cells[0].textContent;
            skuInput.readOnly = true;
            nameInput.value = row.cells[1].textContent;
            categorySelect.value = row.cells[2].textContent.trim();
            unitSelect.value = row.cells[3].textContent.trim();
        } else {
            modalTitle.textContent = "Thêm sản phẩm";
            skuInput.readOnly = false;
            productForm.reset();
        }
        modal.classList.add("open");
    }

    function closeModal() {
        modal.classList.remove("open");
        editingRow = null;
    }

    document.getElementById("btnOpenAddProduct").addEventListener("click", () => openModal(null));
    document.getElementById("btnCloseProductModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelProductModal").addEventListener("click", closeModal);

    tableBody.addEventListener("click", function (e) {
        const row = e.target.closest("tr");
        if (!row) return;

        if (e.target.classList.contains("btn-edit-product")) {
            openModal(row);
        } else if (e.target.classList.contains("btn-lock-product")) {
            row.cells[4].innerHTML = `<span class="badge badge-danger">Đã khóa</span>`;
            row.cells[5].innerHTML = `<a href="javascript:void(0)" class="link-action btn-unlock-product">Mở khóa</a>`;
        } else if (e.target.classList.contains("btn-unlock-product")) {
            row.cells[4].innerHTML = `<span class="badge badge-success">Đang bán</span>`;
            row.cells[5].innerHTML = `
                <a href="javascript:void(0)" class="link-action btn-edit-product">Sửa</a> ·
                <a href="javascript:void(0)" class="link-action btn-lock-product">Khóa</a>
            `;
        }
    });

    productForm.addEventListener("submit", function (e) {
        e.preventDefault();
        if (editingRow) {
            editingRow.cells[1].textContent = nameInput.value.trim();
            editingRow.cells[2].textContent = categorySelect.value;
            editingRow.cells[3].textContent = unitSelect.value;
        } else {
            const newRow = document.createElement("tr");
            newRow.innerHTML = `
                <td class="fw-medium">${skuInput.value.trim().toUpperCase()}</td>
                <td>${nameInput.value.trim()}</td>
                <td>${categorySelect.value}</td>
                <td>${unitSelect.value}</td>
                <td><span class="badge badge-success">Đang bán</span></td>
                <td class="text-right">
                    <a href="javascript:void(0)" class="link-action btn-edit-product">Sửa</a> ·
                    <a href="javascript:void(0)" class="link-action btn-lock-product">Khóa</a>
                </td>
            `;
            tableBody.appendChild(newRow);
        }
        closeModal();
    });
});
// ================= NÚT THAO TÁC SẢN PHẨM (SỬA / KHÓA / MỞ KHÓA) =================
(function initProductActionButtons() {
    const LOCKED_PRODUCTS_KEY = "bhk_locked_products_v1";
    const EDITED_PRODUCTS_KEY = "bhk_edited_products_v1";
    const tableBody = document.querySelector(".data-table tbody");
    if (!tableBody) return;

    if (!document.getElementById("productActionBtnStyles")) {
        const style = document.createElement("style");
        style.id = "productActionBtnStyles";
        style.textContent = `
            .tbl-action-group { display: inline-flex; align-items: center; justify-content: flex-end; gap: 6px; flex-wrap: nowrap; }
            .tbl-btn { display: inline-flex; align-items: center; gap: 4px; padding: 5px 11px; font-size: 12px; font-weight: 600; border-radius: 6px; border: 1px solid transparent; cursor: pointer; transition: all 0.15s ease; white-space: nowrap; line-height: 1.2; }
            .tbl-btn-edit { background: #f8fafc; color: #334155; border-color: #cbd5e1; }
            .tbl-btn-edit:hover { background: #e2e8f0; color: #0f172a; }
            .tbl-btn-lock { background: #fef2f2; color: #dc2626; border-color: #fecaca; }
            .tbl-btn-lock:hover { background: #fee2e2; }
            .tbl-btn-unlock { background: #f0fdf4; color: #15803d; border-color: #bbf7d0; }
            .tbl-btn-unlock:hover { background: #dcfce7; }
            body.dark-mode .tbl-btn-edit { background: #1e293b; color: #e2e8f0; border-color: #334155; }
            body.dark-mode .tbl-btn-lock { background: rgba(220, 38, 38, 0.18); color: #f87171; border-color: rgba(248, 113, 113, 0.35); }
            body.dark-mode .tbl-btn-unlock { background: rgba(22, 163, 74, 0.18); color: #4ade80; border-color: rgba(74, 222, 128, 0.35); }
        `;
        document.head.appendChild(style);
    }

    // Modal Sửa sản phẩm
    let editModal = document.getElementById("adminEditProductModal");
    if (!editModal) {
        editModal = document.createElement("div");
        editModal.id = "adminEditProductModal";
        editModal.className = "modal-backdrop";
        editModal.innerHTML = `
            <div class="modal-box" style="max-width: 430px; width: 92%;">
                <div class="modal-header" style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 14px;">
                    <div class="card-title" style="font-size: 16px;">Sửa thông tin sản phẩm</div>
                    <button type="button" id="closeEditProdModalBtn" style="font-size: 20px; background: none; border: none; cursor: pointer; color: inherit;">&times;</button>
                </div>
                <form id="adminEditProductForm">
                    <div style="margin-bottom: 12px;">
                        <label style="display: block; font-size: 13px; font-weight: 600; margin-bottom: 5px;">Mã SKU</label>
                        <input type="text" id="editProdSku" class="form-control" disabled style="opacity: 0.75;">
                    </div>
                    <div style="margin-bottom: 12px;">
                        <label for="editProdName" style="display: block; font-size: 13px; font-weight: 600; margin-bottom: 5px;">Tên sản phẩm</label>
                        <input type="text" id="editProdName" class="form-control" required>
                    </div>
                    <div style="margin-bottom: 12px;">
                        <label for="editProdCategory" style="display: block; font-size: 13px; font-weight: 600; margin-bottom: 5px;">Hạng mục</label>
                        <input type="text" id="editProdCategory" class="form-control" required>
                    </div>
                    <div style="margin-bottom: 16px;">
                        <label for="editProdUnit" style="display: block; font-size: 13px; font-weight: 600; margin-bottom: 5px;">Đơn vị tính</label>
                        <input type="text" id="editProdUnit" class="form-control" required>
                    </div>
                    <div class="modal-footer" style="display: flex; justify-content: flex-end; gap: 8px;">
                        <button type="button" class="btn-outline" id="cancelEditProdModalBtn">Hủy</button>
                        <button type="submit" class="btn-primary">Lưu thay đổi</button>
                    </div>
                </form>
            </div>
        `;
        document.body.appendChild(editModal);
    }

    function getLockedProducts() {
        try { return JSON.parse(localStorage.getItem(LOCKED_PRODUCTS_KEY) || '{"SKU0093": true}'); } catch (e) { return { SKU0093: true }; }
    }
    function getEditedProducts() {
        try { return JSON.parse(localStorage.getItem(EDITED_PRODUCTS_KEY) || "{}"); } catch (e) { return {}; }
    }

    let editingRow = null;
    let editingSku = "";

    function closeEditModal() { editModal.classList.remove("open"); }
    document.getElementById("closeEditProdModalBtn").addEventListener("click", closeEditModal);
    document.getElementById("cancelEditProdModalBtn").addEventListener("click", closeEditModal);
    editModal.addEventListener("click", e => { if (e.target === editModal) closeEditModal(); });

    document.getElementById("adminEditProductForm").addEventListener("submit", function (e) {
        e.preventDefault();
        if (!editingRow) return;

        const newName = document.getElementById("editProdName").value.trim();
        const newCat = document.getElementById("editProdCategory").value.trim();
        const newUnit = document.getElementById("editProdUnit").value.trim();

        const cells = editingRow.querySelectorAll("td");
        cells[1].textContent = newName;
        cells[2].textContent = newCat;
        cells[3].textContent = newUnit;

        const edited = getEditedProducts();
        edited[editingSku] = { name: newName, category: newCat, unit: newUnit };
        localStorage.setItem(EDITED_PRODUCTS_KEY, JSON.stringify(edited));

        closeEditModal();
    });

    function enhanceProductRows() {
        const lockedMap = getLockedProducts();
        const editedMap = getEditedProducts();
        const rows = Array.from(tableBody.querySelectorAll("tr"));

        rows.forEach(row => {
            const cells = row.querySelectorAll("td");
            if (cells.length < 6) return;

            const sku = cells[0].textContent.trim().toUpperCase();
            if (editedMap[sku]) {
                cells[1].textContent = editedMap[sku].name;
                cells[2].textContent = editedMap[sku].category;
                cells[3].textContent = editedMap[sku].unit;
            }

            const statusCell = cells[4];
            const actionCell = cells[5];
            const initialLocked = statusCell.textContent.trim().includes("Đã khóa");
            const isLocked = typeof lockedMap[sku] === "boolean" ? lockedMap[sku] : initialLocked;

            statusCell.innerHTML = isLocked
                ? `<span class="badge-pill" style="background:#fee2e2;color:#b91c1c;">Đã khóa</span>`
                : `<span class="badge-pill" style="background:#dcfce7;color:#15803d;">Đang bán</span>`;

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

    enhanceProductRows();
    const observer = new MutationObserver(() => {
        observer.disconnect();
        enhanceProductRows();
        observer.observe(tableBody, { childList: true });
    });
    observer.observe(tableBody, { childList: true });

    tableBody.addEventListener("click", function (e) {
        const btn = e.target.closest(".tbl-btn");
        if (!btn) return;

        const act = btn.getAttribute("data-act");
        const row = btn.closest("tr");
        const cells = row.querySelectorAll("td");
        const sku = cells[0]?.textContent.trim().toUpperCase() || "";
        const productName = cells[1]?.textContent.trim() || "";
        const category = cells[2]?.textContent.trim() || "";
        const unit = cells[3]?.textContent.trim() || "";

        if (act === "edit") {
            e.preventDefault();
            e.stopImmediatePropagation();
            editingRow = row;
            editingSku = sku;
            document.getElementById("editProdSku").value = sku;
            document.getElementById("editProdName").value = productName;
            document.getElementById("editProdCategory").value = category;
            document.getElementById("editProdUnit").value = unit;
            editModal.classList.add("open");
        } else if (act === "lock") {
            if (!confirm(`Bạn có chắc muốn KHÓA sản phẩm "${productName}" (${sku}) không?`)) return;
            const map = getLockedProducts();
            map[sku] = true;
            localStorage.setItem(LOCKED_PRODUCTS_KEY, JSON.stringify(map));
            enhanceProductRows();
        } else if (act === "unlock") {
            const map = getLockedProducts();
            map[sku] = false;
            localStorage.setItem(LOCKED_PRODUCTS_KEY, JSON.stringify(map));
            enhanceProductRows();
        }
    });
})();