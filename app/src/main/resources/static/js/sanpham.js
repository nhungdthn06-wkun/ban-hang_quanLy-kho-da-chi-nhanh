document.addEventListener("DOMContentLoaded", async function () {
    const searchInput = document.getElementById("productSearchInput");
    const catFilter = document.getElementById("productCategoryFilter");
    const tbody = document.querySelector("#productsTable tbody");
    const modal = document.getElementById("productModal");
    const modalTitle = document.getElementById("productModalTitle");
    const form = document.getElementById("productForm");
    const skuInput = document.getElementById("prodSkuInput");
    const nameInput = document.getElementById("prodNameInput");
    const catSelect = document.getElementById("prodCategorySelect");
    const unitSelect = document.getElementById("prodUnitSelect");

    let products = [];
    let categories = [];
    let units = [];
    let editingSku = null;

    function openModal(sp) {
        editingSku = sp ? sp.maSP : null;
        modalTitle.textContent = sp ? `Sửa sản phẩm ${sp.maSP}` : "Thêm sản phẩm";
        skuInput.value = sp ? sp.maSP : "";
        skuInput.readOnly = !!sp;
        nameInput.value = sp ? sp.tenSP : "";
        if (sp && catSelect.querySelector(`option[value="${sp.maDanhMuc}"]`)) catSelect.value = sp.maDanhMuc;
        if (sp && unitSelect.querySelector(`option[value="${sp.maDVT}"]`)) unitSelect.value = sp.maDVT;
        modal.classList.add("show");
    }

    function closeModal() { modal.classList.remove("show"); }

    function render() {
        const kw = (searchInput.value || "").trim().toLowerCase();
        const selectedCat = catFilter.value;
        const catMap = new Map(categories.map(c => [c.maDanhMuc, c.tenDanhMuc]));
        const unitMap = new Map(units.map(u => [u.MaDVT, u.TenDVT]));

        const filtered = products.filter(p => {
            const matchCat = selectedCat === "all" || String(p.maDanhMuc) === selectedCat;
            const text = `${p.maSP} ${p.tenSP}`.toLowerCase();
            return matchCat && (!kw || text.includes(kw));
        });

        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; color:#64748b; padding:18px;">Không có sản phẩm phù hợp.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(p => {
            const active = p.trangThai !== false;
            return `
                <tr>
                    <td class="fw-medium">${DT02.esc(p.maSP)}</td>
                    <td>${DT02.esc(p.tenSP)}</td>
                    <td>${DT02.esc(catMap.get(p.maDanhMuc) || ("DM #" + p.maDanhMuc))}</td>
                    <td>${DT02.esc(unitMap.get(p.maDVT) || p.maDVT)}</td>
                    <td>${active ? '<span class="badge badge-success">Đang bán</span>' : '<span class="badge badge-danger">Đã khóa</span>'}</td>
                    <td class="text-right">
                        <a href="javascript:void(0)" class="link-action btn-edit-product" data-sku="${DT02.esc(p.maSP)}">Sửa</a> ·
                        <a href="javascript:void(0)" class="link-action btn-toggle-product" data-sku="${DT02.esc(p.maSP)}">${active ? "Khóa" : "Mở khóa"}</a>
                    </td>
                </tr>
            `;
        }).join("");

        tbody.querySelectorAll(".btn-edit-product").forEach(a => a.addEventListener("click", () => {
            const sp = products.find(x => x.maSP === a.dataset.sku);
            if (sp) openModal(sp);
        }));

        tbody.querySelectorAll(".btn-toggle-product").forEach(a => a.addEventListener("click", async () => {
            const sp = products.find(x => x.maSP === a.dataset.sku);
            if (!sp) return;
            try {
                await DT02.post("/api/danh-muc/san-pham", { ...sp, trangThai: !(sp.trangThai !== false) });
                DT02.showToast(`Đã ${sp.trangThai !== false ? "khóa" : "mở khóa"} sản phẩm ${sp.maSP}!`, "success");
                await load();
            } catch (_) {}
        }));
    }

    async function load() {
        try {
            const [spList, dmList, dvtList] = await Promise.all([
                DT02.get("/api/danh-muc/san-pham"),
                DT02.get("/api/danh-muc/danh-muc-sp"),
                DT02.get("/api/danh-muc/don-vi-tinh")
            ]);
            products = spList || [];
            categories = dmList || [];
            units = dvtList || [];

            catFilter.innerHTML =
                `<option value="all">Tất cả hạng mục</option>` +
                categories.map(c => `<option value="${c.maDanhMuc}">${DT02.esc(c.tenDanhMuc)}</option>`).join("");
            catSelect.innerHTML = categories.map(c => `<option value="${c.maDanhMuc}">${DT02.esc(c.tenDanhMuc)}</option>`).join("");
            unitSelect.innerHTML = units.map(u => `<option value="${DT02.esc(u.MaDVT)}">${DT02.esc(u.TenDVT)} (${DT02.esc(u.MaDVT)})</option>`).join("");

            render();
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="6" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    document.getElementById("btnOpenAddProduct").addEventListener("click", () => openModal(null));
    document.getElementById("btnCloseProductModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelProductModal").addEventListener("click", closeModal);
    searchInput.addEventListener("input", render);
    catFilter.addEventListener("change", render);

    form.addEventListener("submit", async function (e) {
        e.preventDefault();
        const existing = editingSku ? products.find(x => x.maSP === editingSku) : null;
        const payload = {
            maSP: skuInput.value.trim(),
            tenSP: nameInput.value.trim(),
            maDanhMuc: Number(catSelect.value),
            maDVT: unitSelect.value,
            trangThai: existing ? existing.trangThai : true
        };
        try {
            await DT02.post("/api/danh-muc/san-pham", payload);
            DT02.showToast(`Đã lưu sản phẩm ${payload.maSP}!`, "success");
            closeModal();
            await load();
        } catch (_) {}
    });

    await load();
});
