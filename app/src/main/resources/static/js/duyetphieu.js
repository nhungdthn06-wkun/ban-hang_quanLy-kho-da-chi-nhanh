document.addEventListener("DOMContentLoaded", async function () {
    const tabs = document.querySelectorAll("#approvalTabs .filter-tab");
    const tbody = document.querySelector("#warehouseApprovalsTable tbody");

    let items = [];
    let currentFilter = "pending";

    function loaiLabel(loai) {
        const map = { PN: "Nhập kho", PX: "Xuất kho", DC: "Điều chuyển", KK: "Kiểm kê", YC_HUY: "Hủy đơn", YC_DOI_TRA: "Đổi trả" };
        return map[loai] || loai;
    }

    function render() {
        const filtered = items.filter(it => currentFilter === "pending" || loaiLabel(it.LoaiPhieu) === currentFilter);
        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; color:#64748b; padding:20px;">Không có chứng từ nào đang chờ bạn duyệt.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(it => {
            const isReceive = it.ViecCanLam === "XAC_NHAN_NHAN";
            return `
                <tr>
                    <td class="fw-medium">${DT02.esc(it.SoChungTu)} <small style="color:#64748b;">(${DT02.esc(it.MaKho)}${it.MaKhoNhan ? " → " + DT02.esc(it.MaKhoNhan) : ""})</small></td>
                    <td>${DT02.esc(loaiLabel(it.LoaiPhieu))}</td>
                    <td>
                        <span class="staff-cell">
                            <span class="mini-avatar">${DT02.esc(DT02.initials(it.TenNguoiLap))}</span>
                            ${DT02.esc(it.TenNguoiLap)}
                        </span>
                    </td>
                    <td>${DT02.formatDateShort(it.NgayLap)}</td>
                    <td><span class="badge badge-warning">${isReceive ? "Chờ xác nhận nhận" : "Chờ duyệt"}</span></td>
                    <td class="text-right">
                        <div style="display: inline-flex; gap: 8px;">
                            ${isReceive
                                ? `<button type="button" class="btn-success btn-act" data-loai="${it.LoaiPhieu}" data-id="${it.MaPhieu}" data-act="receive" style="height:32px; padding:0 14px;">Xác nhận nhận</button>`
                                : `
                                    <button type="button" class="btn-danger-outline btn-act" data-loai="${it.LoaiPhieu}" data-id="${it.MaPhieu}" data-act="reject" style="height:32px; padding:0 12px;">Từ chối</button>
                                    <button type="button" class="btn-success btn-act" data-loai="${it.LoaiPhieu}" data-id="${it.MaPhieu}" data-act="approve" style="height:32px; padding:0 14px;">Duyệt</button>
                                `}
                        </div>
                    </td>
                </tr>
            `;
        }).join("");

        tbody.querySelectorAll(".btn-act").forEach(btn => {
            btn.addEventListener("click", async function () {
                const loai = this.dataset.loai;
                const id = this.dataset.id;
                const act = this.dataset.act;
                const dongY = act === "approve";
                try {
                    if (act === "receive") {
                        await DT02.post(`/api/dieu-chuyen/${id}/nhan-hang`, {});
                    } else if (loai === "PN") {
                        await DT02.post(`/api/phieu-kho/phieu-nhap/${id}/duyet?dongY=${dongY}`);
                    } else if (loai === "PX") {
                        await DT02.post(`/api/phieu-kho/phieu-xuat/${id}/duyet?dongY=${dongY}`);
                    } else if (loai === "DC") {
                        await DT02.post(`/api/dieu-chuyen/${id}/duyet?dongY=${dongY}`);
                    } else if (loai === "KK") {
                        await DT02.post(`/api/kiem-ke/${id}/duyet?dongY=${dongY}`);
                    } else if (loai === "YC_HUY" || loai === "YC_DOI_TRA") {
                        await DT02.post(`/api/ban-hang/yeu-cau-doi-tra/${id}/duyet?dongY=${dongY}`);
                    }
                    DT02.showToast(act === "reject" ? "Đã từ chối chứng từ!" : "Đã xử lý duyệt thành công!", "success");
                    await load();
                } catch (_) {}
            });
        });
    }

    async function load() {
        try {
            items = await DT02.get("/api/bao-cao/phieu-cho-duyet");
            render();
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="6" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    tabs.forEach(tab => {
        tab.addEventListener("click", function () {
            tabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");
            currentFilter = this.getAttribute("data-filter");
            render();
        });
    });

    await load();
});
