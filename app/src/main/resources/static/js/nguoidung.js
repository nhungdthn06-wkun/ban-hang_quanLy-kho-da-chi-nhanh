document.addEventListener("DOMContentLoaded", async function () {
    const searchInput = document.getElementById("userSearchInput");
    const roleFilter = document.getElementById("userRoleFilter");
    const tbody = document.querySelector("#usersTable tbody");

    const resetModal = document.getElementById("adminResetPwdModal");
    const resetTargetText = document.getElementById("adminResetPwdTargetText");
    const resetForm = document.getElementById("adminResetPwdForm");
    const resetPwdInput = document.getElementById("adminCustomNewPwd");

    let users = [];
    let resetUsername = null;

    function render() {
        const kw = (searchInput.value || "").trim().toLowerCase();
        const role = roleFilter.value;
        const filtered = users.filter(u => {
            const matchRole = role === "all" || u.TenVaiTro === role || u.MaVaiTro === role;
            const text = `NV${u.MaNV} ${u.HoTen || ""} ${u.TenDangNhap || ""} ${u.TenChiNhanh || ""} ${u.KhoPhanCong || ""}`.toLowerCase();
            return matchRole && (!kw || text.includes(kw));
        });

        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="7" style="text-align:center; color:#64748b; padding:18px;">Không tìm thấy người dùng.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(u => {
            const active = u.TaiKhoanHoatDong !== false && u.TaiKhoanHoatDong !== 0;
            const scope = u.KhoPhanCong || u.TenChiNhanh || "Toàn hệ thống";
            return `
                <tr>
                    <td class="fw-medium">NV${String(u.MaNV).padStart(3, "0")}</td>
                    <td>${DT02.esc(u.HoTen)}</td>
                    <td>${DT02.esc(u.TenVaiTro)}</td>
                    <td>${DT02.esc(scope)}</td>
                    <td class="fw-medium">${DT02.esc(u.TenDangNhap || "—")}</td>
                    <td>${active ? '<span class="badge badge-success">Hoạt động</span>' : '<span class="badge badge-danger">Đã khóa</span>'}</td>
                    <td class="text-right">
                        ${u.TenDangNhap ? `
                            <a href="javascript:void(0)" class="link-action btn-toggle-user" data-user="${DT02.esc(u.TenDangNhap)}" data-active="${active ? 1 : 0}">${active ? "Khóa" : "Mở khóa"}</a> ·
                            <a href="javascript:void(0)" class="link-action btn-reset-pw" data-user="${DT02.esc(u.TenDangNhap)}" data-name="${DT02.esc(u.HoTen)}">Đặt lại MK</a>
                        ` : "—"}
                    </td>
                </tr>
            `;
        }).join("");

        tbody.querySelectorAll(".btn-toggle-user").forEach(a => a.addEventListener("click", async () => {
            const username = a.dataset.user;
            const currentlyActive = a.dataset.active === "1";
            try {
                await DT02.put(`/api/quan-tri/tai-khoan/${encodeURIComponent(username)}/trang-thai?hoatDong=${!currentlyActive}`);
                DT02.showToast(`Đã ${currentlyActive ? "khóa" : "mở khóa"} tài khoản ${username}!`, "success");
                await load();
            } catch (_) {}
        }));

        tbody.querySelectorAll(".btn-reset-pw").forEach(a => a.addEventListener("click", () => {
            resetUsername = a.dataset.user;
            resetTargetText.textContent = `Đặt lại mật khẩu BCrypt mới cho tài khoản "${resetUsername}" (${a.dataset.name}).`;
            resetPwdInput.value = "";
            resetModal.classList.add("show");
        }));
    }

    async function load() {
        try {
            users = await DT02.get("/api/quan-tri/nguoi-dung");
            const roles = [...new Set(users.map(u => u.TenVaiTro).filter(Boolean))];
            roleFilter.innerHTML =
                `<option value="all">Tất cả vai trò</option>` +
                roles.map(r => `<option value="${DT02.esc(r)}">${DT02.esc(r)}</option>`).join("");
            render();
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="7" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    searchInput.addEventListener("input", render);
    roleFilter.addEventListener("change", render);

    const closeReset = () => resetModal.classList.remove("show");
    document.getElementById("closeAdminResetPwdBtn")?.addEventListener("click", closeReset);
    document.getElementById("cancelAdminResetPwdBtn")?.addEventListener("click", closeReset);
    resetForm?.addEventListener("submit", async function (e) {
        e.preventDefault();
        const pw = resetPwdInput.value.trim();
        if (!resetUsername || pw.length < 6) {
            DT02.showToast("Mật khẩu mới phải có ít nhất 6 ký tự.", "error");
            return;
        }
        try {
            await DT02.put(`/api/quan-tri/tai-khoan/${encodeURIComponent(resetUsername)}/mat-khau`, { matKhauMoi: pw });
            DT02.showToast(`Đã đặt lại mật khẩu mới cho ${resetUsername}!`, "success");
            closeReset();
        } catch (_) {}
    });

    document.getElementById("btnOpenAddUser")?.addEventListener("click", () => {
        DT02.showToast("Danh sách tài khoản đồng bộ từ CSDL (vw_NguoiDungTaiKhoan). Dùng Khóa/Mở khóa hoặc Đặt lại MK trực tiếp trên bảng.", "success");
    });

    await load();
});
