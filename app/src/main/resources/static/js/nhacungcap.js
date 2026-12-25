document.addEventListener("DOMContentLoaded", async function () {
    const searchInput = document.getElementById("supplierSearchInput");
    const tbody = document.querySelector("#suppliersTable tbody");
    const modal = document.getElementById("supplierModal");
    const modalTitle = document.getElementById("supplierModalTitle");
    const form = document.getElementById("supplierForm");
    const nameInput = document.getElementById("supNameInput");
    const phoneInput = document.getElementById("supPhoneInput");
    const addressInput = document.getElementById("supAddressInput");
    const statusSelect = document.getElementById("supStatusSelect");

    let suppliers = [];
    let editingCode = null;

    function openModal(ncc) {
        editingCode = ncc ? ncc.maNCC : null;
        modalTitle.textContent = ncc ? `Sửa nhà cung cấp ${ncc.maNCC}` : "Thêm nhà cung cấp";
        nameInput.value = ncc ? ncc.tenNCC : "";
        phoneInput.value = ncc ? (ncc.soDienThoai || "") : "";
        addressInput.value = ncc ? (ncc.diaChi || "") : "";
        statusSelect.value = (ncc && ncc.trangThai === false) ? "Đã khóa" : "Hoạt động";
        modal.classList.add("show");
    }

    function closeModal() { modal.classList.remove("show"); }

    function render() {
        const kw = (searchInput.value || "").trim().toLowerCase();
        const filtered = suppliers.filter(s => `${s.maNCC} ${s.tenNCC} ${s.diaChi || ""}`.toLowerCase().includes(kw));
        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; color:#64748b; padding:18px;">Không tìm thấy nhà cung cấp.</td></tr>`;
            return;
        }
        tbody.innerHTML = filtered.map(s => {
            const active = s.trangThai !== false;
            return `
                <tr>
                    <td class="fw-medium">${DT02.esc(s.maNCC)}</td>
                    <td>${DT02.esc(s.tenNCC)}</td>
                    <td>${DT02.esc(s.soDienThoai || "—")}</td>
                    <td>${DT02.esc(s.diaChi || "—")}</td>
                    <td>${active ? '<span class="badge badge-success">Hoạt động</span>' : '<span class="badge badge-danger">Đã khóa</span>'}</td>
                    <td class="text-right"><a href="javascript:void(0)" class="link-action btn-edit-supplier" data-code="${DT02.esc(s.maNCC)}">Sửa</a></td>
                </tr>
            `;
        }).join("");

        tbody.querySelectorAll(".btn-edit-supplier").forEach(a => a.addEventListener("click", () => {
            const found = suppliers.find(x => x.maNCC === a.dataset.code);
            if (found) openModal(found);
        }));
    }

    async function load() {
        try {
            suppliers = await DT02.get("/api/danh-muc/nha-cung-cap");
            render();
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="6" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    document.getElementById("btnOpenAddSupplier").addEventListener("click", () => openModal(null));
    document.getElementById("btnCloseSupplierModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelSupplierModal").addEventListener("click", closeModal);
    searchInput.addEventListener("input", render);

    form.addEventListener("submit", async function (e) {
        e.preventDefault();
        const code = editingCode || `NCC${String(suppliers.length + 1).padStart(2, "0")}`;
        const payload = {
            maNCC: code,
            tenNCC: nameInput.value.trim(),
            soDienThoai: phoneInput.value.trim() || null,
            diaChi: addressInput.value.trim() || null,
            trangThai: statusSelect.value === "Hoạt động"
        };
        try {
            await DT02.post("/api/danh-muc/nha-cung-cap", payload);
            DT02.showToast(`Đã lưu nhà cung cấp ${code}!`, "success");
            closeModal();
            await load();
        } catch (_) {}
    });

    await load();
});
