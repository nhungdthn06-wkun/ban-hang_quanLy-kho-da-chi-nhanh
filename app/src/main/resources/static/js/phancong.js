document.addEventListener("DOMContentLoaded", async function () {
    const form = document.getElementById("assignForm");
    const warehouseSelect = document.getElementById("assignWarehouse");
    const staffSelect = document.getElementById("assignStaff");
    const fromDateInput = document.getElementById("assignFromDate");
    const tbody = document.querySelector("#assignTable tbody");

    if (fromDateInput) fromDateInput.value = new Date().toISOString().slice(0, 10);

    let users = [];

    async function loadAssignments() {
        try {
            const list = await DT02.get("/api/quan-tri/phan-cong");
            if (!list || list.length === 0) {
                tbody.innerHTML = `<tr><td colspan="5" style="text-align:center; color:#64748b; padding:18px;">Chưa có phân công kho nào.</td></tr>`;
                return;
            }
            tbody.innerHTML = list.map(pc => `
                <tr>
                    <td>${DT02.esc(pc.MaKho)} – ${DT02.esc(pc.TenKho)}</td>
                    <td>
                        <span class="staff-cell">
                            <span class="mini-avatar">${DT02.esc(DT02.initials(pc.HoTen))}</span>
                            ${DT02.esc(pc.HoTen)}
                        </span>
                    </td>
                    <td>${pc.LoaiPhanCong === "QUAN_LY" ? "Quản lý kho" : DT02.esc(pc.TenVaiTro)}</td>
                    <td>${DT02.formatDateShort(pc.NgayPhanCong)}</td>
                    <td><span class="badge badge-success">Hoạt động</span></td>
                </tr>
            `).join("");
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="5" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    try {
        const [khoList, userList] = await Promise.all([
            DT02.get("/api/danh-muc/kho"),
            DT02.get("/api/quan-tri/nguoi-dung").catch(() => [])
        ]);
        users = userList || [];
        warehouseSelect.innerHTML = (khoList || []).map(k =>
            `<option value="${DT02.esc(k.maKho)}">${DT02.esc(k.maKho)} – ${DT02.esc(k.tenKho)} (${DT02.esc(k.maChiNhanh)})</option>`
        ).join("");
        if (users.length > 0) {
            staffSelect.innerHTML = users.filter(u => u.MaVaiTro !== "QUAN_TRI" && u.MaVaiTro !== "QL_CHI_NHANH").map(u =>
                `<option value="${u.MaNV}|${u.MaVaiTro}">${DT02.esc(u.HoTen)} (${DT02.esc(u.TenVaiTro)} · ${DT02.esc(u.MaChiNhanh || "")})</option>`
            ).join("");
        }
        await loadAssignments();
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="5" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
    }

    document.getElementById("btnFocusAssign")?.addEventListener("click", () => warehouseSelect.focus());

    form.addEventListener("submit", async function (e) {
        e.preventDefault();
        const maKho = warehouseSelect.value;
        const [maNVStr, maVaiTro] = (staffSelect.value || "").split("|");
        const maNV = Number(maNVStr);
        if (!maKho || !maNV) {
            DT02.showToast("Vui lòng chọn kho và nhân viên.", "error");
            return;
        }
        const loaiPhanCong = maVaiTro === "QL_KHO" ? "QUAN_LY" : "NHAN_VIEN";
        try {
            await DT02.post("/api/quan-tri/phan-cong", { maNV, maKho, loaiPhanCong });
            DT02.showToast("Đã lưu phân công kho vào CSDL!", "success");
            await loadAssignments();
        } catch (_) {}
    });
});
