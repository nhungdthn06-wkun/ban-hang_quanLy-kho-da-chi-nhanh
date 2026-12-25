document.addEventListener("DOMContentLoaded", async function () {
    const branchesTbody = document.querySelector("#branchesTable tbody");
    const selectBranch = document.getElementById("selectBranchStep");
    const emptyHint = document.getElementById("warehouseEmptyHint");
    const warehousesCard = document.getElementById("warehousesCard");
    const warehousesTitle = document.getElementById("warehousesCardTitle");
    const warehousesTbody = document.querySelector("#warehousesTable tbody");

    const modal = document.getElementById("branchModal");
    const modalTitle = document.getElementById("branchModalTitle");
    const form = document.getElementById("branchForm");
    const codeInput = document.getElementById("branchCodeInput");
    const nameInput = document.getElementById("branchNameInput");
    const addressInput = document.getElementById("branchAddressInput");

    let branches = [];
    let editingCode = null;

    function openModal(cn) {
        editingCode = cn ? cn.maChiNhanh : null;
        modalTitle.textContent = cn ? `Sửa chi nhánh ${cn.maChiNhanh}` : "Thêm chi nhánh";
        codeInput.value = cn ? cn.maChiNhanh : "";
        codeInput.readOnly = !!cn;
        nameInput.value = cn ? cn.tenChiNhanh : "";
        addressInput.value = cn ? (cn.diaChi || "") : "";
        modal.classList.add("show");
    }

    function closeModal() { modal.classList.remove("show"); }

    async function loadWarehouses(maChiNhanh) {
        if (!maChiNhanh) {
            emptyHint.style.display = "block";
            warehousesCard.style.display = "none";
            return;
        }
        emptyHint.style.display = "none";
        warehousesCard.style.display = "block";
        const cn = branches.find(b => b.maChiNhanh === maChiNhanh);
        warehousesTitle.textContent = `Danh sách kho trực thuộc ${maChiNhanh}${cn ? " – " + cn.tenChiNhanh : ""}`;
        try {
            const list = await DT02.get(`/api/danh-muc/kho?maChiNhanh=${encodeURIComponent(maChiNhanh)}`);
            if (!list || list.length === 0) {
                warehousesTbody.innerHTML = `<tr><td colspan="4" style="color:#64748b;">Chi nhánh chưa có kho nào.</td></tr>`;
                return;
            }
            warehousesTbody.innerHTML = list.map(k => `
                <tr>
                    <td class="fw-medium">${DT02.esc(k.maKho)}</td>
                    <td>${DT02.esc(k.tenKho)}</td>
                    <td>${DT02.esc(k.maChiNhanh)}</td>
                    <td>${k.trangThai !== false ? '<span class="badge badge-success">Hoạt động</span>' : '<span class="badge badge-danger">Đã khóa</span>'}</td>
                </tr>
            `).join("");
        } catch (err) {
            warehousesTbody.innerHTML = `<tr><td colspan="4" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    async function loadBranches() {
        try {
            branches = await DT02.get("/api/danh-muc/chi-nhanh");
            branchesTbody.innerHTML = branches.map(b => `
                <tr class="clickable-row" data-branch="${DT02.esc(b.maChiNhanh)}">
                    <td class="fw-medium">${DT02.esc(b.maChiNhanh)}</td>
                    <td>${DT02.esc(b.tenChiNhanh)}</td>
                    <td>${DT02.esc(b.diaChi || "—")}</td>
                    <td>${b.trangThai !== false ? '<span class="badge badge-success">Hoạt động</span>' : '<span class="badge badge-danger">Đã khóa</span>'}</td>
                    <td class="text-right">
                        <a href="javascript:void(0)" class="link-action btn-edit-branch" data-code="${DT02.esc(b.maChiNhanh)}">Sửa</a>
                    </td>
                </tr>
            `).join("");

            selectBranch.innerHTML =
                `<option value="">— Chọn chi nhánh —</option>` +
                branches.map(b => `<option value="${DT02.esc(b.maChiNhanh)}">${DT02.esc(b.maChiNhanh)} – ${DT02.esc(b.tenChiNhanh)}</option>`).join("");

            branchesTbody.querySelectorAll(".btn-edit-branch").forEach(a => a.addEventListener("click", (e) => {
                e.stopPropagation();
                const cn = branches.find(x => x.maChiNhanh === a.dataset.code);
                if (cn) openModal(cn);
            }));

            branchesTbody.querySelectorAll("tr[data-branch]").forEach(tr => tr.addEventListener("click", () => {
                selectBranch.value = tr.dataset.branch;
                loadWarehouses(tr.dataset.branch);
            }));
        } catch (err) {
            branchesTbody.innerHTML = `<tr><td colspan="5" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    selectBranch.addEventListener("change", () => loadWarehouses(selectBranch.value));
    document.getElementById("btnOpenAddBranch").addEventListener("click", () => openModal(null));
    document.getElementById("btnCloseBranchModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelBranchModal").addEventListener("click", closeModal);

    form.addEventListener("submit", async function (e) {
        e.preventDefault();
        const existing = editingCode ? branches.find(b => b.maChiNhanh === editingCode) : null;
        const payload = {
            maChiNhanh: codeInput.value.trim(),
            tenChiNhanh: nameInput.value.trim(),
            diaChi: addressInput.value.trim() || null,
            trangThai: existing ? existing.trangThai : true
        };
        try {
            await DT02.post("/api/danh-muc/chi-nhanh", payload);
            DT02.showToast(`Đã lưu chi nhánh ${payload.maChiNhanh}!`, "success");
            closeModal();
            await loadBranches();
        } catch (_) {}
    });

    await loadBranches();
});
