document.addEventListener("DOMContentLoaded", async function () {
    const searchInput = document.getElementById("customerSearchInput");
    const tbody = document.querySelector("#customerTable tbody");
    const modal = document.getElementById("customerModal");
    const modalTitle = document.getElementById("customerModalTitle");
    const form = document.getElementById("customerForm");
    const nameInput = document.getElementById("custNameInput");
    const phoneInput = document.getElementById("custPhoneInput");
    const emailInput = document.getElementById("custEmailInput");
    const statusSelect = document.getElementById("custStatusSelect");

    let customers = [];
    let editingId = null;

    function openModal(kh) {
        editingId = kh ? kh.maKH : null;
        modalTitle.textContent = kh ? `Sửa khách hàng KH${String(kh.maKH).padStart(4, "0")}` : "Thêm khách hàng";
        nameInput.value = kh ? kh.hoTen : "";
        phoneInput.value = kh ? (kh.soDienThoai || "") : "";
        emailInput.value = kh ? (kh.email || "") : "";
        statusSelect.value = (kh && kh.trangThai === false) ? "Đã khóa" : "Hoạt động";
        modal.classList.add("show");
    }

    function closeModal() { modal.classList.remove("show"); }

    function render() {
        const kw = (searchInput.value || "").trim().toLowerCase();
        const filtered = customers.filter(k => {
            const text = `KH${k.maKH} ${k.hoTen || ""} ${k.soDienThoai || ""} ${k.email || ""}`.toLowerCase();
            return !kw || text.includes(kw);
        });

        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; color:#64748b; padding:18px;">Không tìm thấy khách hàng.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(k => {
            const active = k.trangThai !== false;
            return `
                <tr>
                    <td class="fw-medium">KH${String(k.maKH).padStart(4, "0")}</td>
                    <td>${DT02.esc(k.hoTen)}</td>
                    <td>${DT02.esc(k.soDienThoai || "—")}</td>
                    <td>${DT02.esc(k.email || "—")}</td>
                    <td>${active ? '<span class="badge badge-success">Hoạt động</span>' : '<span class="badge badge-danger">Đã khóa</span>'}</td>
                    <td class="text-right"><a href="javascript:void(0)" class="link-action btn-edit-customer" data-id="${k.maKH}">Sửa</a></td>
                </tr>
            `;
        }).join("");

        tbody.querySelectorAll(".btn-edit-customer").forEach(a => a.addEventListener("click", () => {
            const kh = customers.find(x => String(x.maKH) === a.dataset.id);
            if (kh) openModal(kh);
        }));
    }

    async function load() {
        try {
            customers = await DT02.get("/api/danh-muc/khach-hang");
            render();
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="6" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    document.getElementById("btnOpenAddCustomer").addEventListener("click", () => openModal(null));
    document.getElementById("btnCloseCustomerModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelCustomerModal").addEventListener("click", closeModal);
    searchInput.addEventListener("input", render);

    form.addEventListener("submit", async function (e) {
        e.preventDefault();
        const payload = {
            maKH: editingId,
            hoTen: nameInput.value.trim(),
            soDienThoai: phoneInput.value.trim() || null,
            email: emailInput.value.trim() || null,
            trangThai: statusSelect.value === "Hoạt động"
        };
        try {
            await DT02.post("/api/danh-muc/khach-hang", payload);
            DT02.showToast("Đã lưu thông tin khách hàng!", "success");
            closeModal();
            await load();
        } catch (_) {}
    });

    await load();
});
