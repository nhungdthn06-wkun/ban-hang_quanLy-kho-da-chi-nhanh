document.addEventListener("DOMContentLoaded", async function () {
    const tabs = document.querySelectorAll("#transferTabs .filter-tab");
    const tbody = document.querySelector("#transfersTable tbody");

    let transfers = [];
    let myKhoSet = new Set();
    let currentFilter = "all";

    function matchTab(trangThai, tabStatus) {
        if (tabStatus === "all") return true;
        if (tabStatus === "Chờ duyệt") return trangThai === "CHO_DUYET" || trangThai === "DA_DUYET";
        if (tabStatus === "Đang vận chuyển") return trangThai === "DANG_VAN_CHUYEN";
        if (tabStatus === "Hoàn tất") return trangThai === "HOAN_TAT";
        return true;
    }

    function render() {
        const filtered = transfers.filter(dc => matchTab(dc.TrangThai, currentFilter));
        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; color:#64748b; padding:18px;">Không có phiếu điều chuyển ở trạng thái này.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(dc => {
            let actionHtml = `<a href="javascript:void(0)" class="link-action btn-view-dc" data-id="${dc.MaPhieu}">Xem</a>`;
            if (dc.TrangThai === "CHO_DUYET" && myKhoSet.has(dc.MaKho)) {
                actionHtml = `
                    <button type="button" class="btn-danger-outline btn-reject-dc" data-id="${dc.MaPhieu}" style="height:30px; padding:0 10px; margin-right:6px;">Từ chối</button>
                    <button type="button" class="btn-success btn-approve-dc" data-id="${dc.MaPhieu}" style="height:30px; padding:0 12px;">Duyệt xuất</button>
                `;
            } else if (dc.TrangThai === "DA_DUYET" && myKhoSet.has(dc.MaKho)) {
                actionHtml = `<button type="button" class="btn-primary btn-ship-dc" data-id="${dc.MaPhieu}" style="height:30px; padding:0 12px;">Xuất hàng</button>`;
            } else if (dc.TrangThai === "DANG_VAN_CHUYEN" && myKhoSet.has(dc.MaKhoNhan)) {
                actionHtml = `<button type="button" class="btn-success btn-recv-dc" data-id="${dc.MaPhieu}" style="height:30px; padding:0 12px;">Xác nhận nhận đủ</button>`;
            }

            return `
                <tr>
                    <td class="fw-medium">${DT02.esc(dc.SoChungTu)}</td>
                    <td>${DT02.esc(dc.MaKho)}</td>
                    <td>${DT02.esc(dc.MaKhoNhan)}</td>
                    <td>NV #${dc.NguoiLap}</td>
                    <td>${DT02.statusBadge(dc.TrangThai)}</td>
                    <td class="text-right">${actionHtml}</td>
                </tr>
            `;
        }).join("");

        tbody.querySelectorAll(".btn-approve-dc").forEach(b => b.addEventListener("click", async () => {
            try {
                await DT02.post(`/api/dieu-chuyen/${b.dataset.id}/duyet?dongY=true`);
                DT02.showToast("Đã duyệt phiếu điều chuyển!", "success");
                await load();
            } catch (_) {}
        }));
        tbody.querySelectorAll(".btn-reject-dc").forEach(b => b.addEventListener("click", async () => {
            try {
                await DT02.post(`/api/dieu-chuyen/${b.dataset.id}/duyet?dongY=false`);
                DT02.showToast("Đã từ chối phiếu điều chuyển!", "success");
                await load();
            } catch (_) {}
        }));
        tbody.querySelectorAll(".btn-ship-dc").forEach(b => b.addEventListener("click", async () => {
            try {
                await DT02.post(`/api/dieu-chuyen/${b.dataset.id}/xuat-hang`);
                DT02.showToast("Đã xuất hàng điều chuyển (Đang vận chuyển)!", "success");
                await load();
            } catch (_) {}
        }));
        tbody.querySelectorAll(".btn-recv-dc").forEach(b => b.addEventListener("click", async () => {
            try {
                await DT02.post(`/api/dieu-chuyen/${b.dataset.id}/nhan-hang`, {});
                DT02.showToast("Đã xác nhận nhận hàng (Hoàn tất)!", "success");
                await load();
            } catch (_) {}
        }));
        tbody.querySelectorAll(".btn-view-dc").forEach(b => b.addEventListener("click", async () => {
            try {
                const items = await DT02.get(`/api/bao-cao/chung-tu/DC/${b.dataset.id}`);
                const lines = (items || []).map(i =>
                    `- ${i.MaSP} (${i.TenSP}): Xuất ${DT02.formatNumber(i.SoLuong)} / Nhận ${i.SoLuongNhan ?? "—"}`
                ).join("\n");
                alert(`Chi tiết phiếu điều chuyển #${b.dataset.id}:\n${lines || "(Không có dòng hàng)"}`);
            } catch (_) {}
        }));
    }

    async function load() {
        try {
            const [me, dcList] = await Promise.all([
                DT02.me(),
                DT02.get("/api/bao-cao/chung-tu?loai=DC")
            ]);
            myKhoSet = new Set((me.warehouses || []).map(w => w.MaKho));
            transfers = dcList || [];
            render();
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="6" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    tabs.forEach(tab => {
        tab.addEventListener("click", function () {
            tabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");
            currentFilter = this.getAttribute("data-status");
            render();
        });
    });

    tabs.forEach(t => t.classList.toggle("active", t.dataset.status === "all"));
    await load();
});
