document.addEventListener("DOMContentLoaded", async function () {
    const tbody = document.querySelector("#paramsTable tbody");
    const modal = document.getElementById("paramModal");
    const form = document.getElementById("paramForm");
    const keyInput = document.getElementById("paramKeyInput");
    const valueInput = document.getElementById("paramValueInput");
    const descInput = document.getElementById("paramDescInput");

    let params = [];

    function openModal(p) {
        keyInput.value = p.TenThamSo;
        valueInput.value = p.GiaTri;
        descInput.value = p.MoTa || "";
        descInput.readOnly = true;
        modal.classList.add("show");
    }

    function closeModal() { modal.classList.remove("show"); }

    async function load() {
        try {
            params = await DT02.get("/api/quan-tri/tham-so");
            if (!params || params.length === 0) {
                tbody.innerHTML = `<tr><td colspan="4" style="text-align:center; color:#64748b; padding:18px;">Không có tham số hệ thống.</td></tr>`;
                return;
            }
            tbody.innerHTML = params.map(p => `
                <tr>
                    <td class="fw-medium">${DT02.esc(p.TenThamSo)}</td>
                    <td class="text-right fw-medium">${DT02.esc(p.GiaTri)}</td>
                    <td style="padding-left: 16px;">${DT02.esc(p.MoTa || "—")}</td>
                    <td class="text-right">
                        <a href="javascript:void(0)" class="link-action btn-edit-param" data-key="${DT02.esc(p.TenThamSo)}">Sửa</a>
                    </td>
                </tr>
            `).join("");

            tbody.querySelectorAll(".btn-edit-param").forEach(a => a.addEventListener("click", () => {
                const found = params.find(x => x.TenThamSo === a.dataset.key);
                if (found) openModal(found);
            }));
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="4" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    document.getElementById("btnCloseParamModal").addEventListener("click", closeModal);
    document.getElementById("btnCancelParamModal").addEventListener("click", closeModal);

    form.addEventListener("submit", async function (e) {
        e.preventDefault();
        const key = keyInput.value.trim();
        const giaTri = String(valueInput.value).trim();
        try {
            await DT02.put(`/api/quan-tri/tham-so/${encodeURIComponent(key)}`, { giaTri });
            DT02.showToast(`Đã cập nhật tham số ${key} = ${giaTri} (đã ghi nhật ký kiểm toán)!`, "success");
            closeModal();
            await load();
        } catch (_) {}
    });

    await load();
});
