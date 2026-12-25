document.addEventListener("DOMContentLoaded", async function () {
    const tbody = document.querySelector("#requestTable tbody");
    const filterTabs = document.querySelectorAll("#requestFilterTabs .filter-tab");
    const detailTitle = document.getElementById("detailTitle");
    const detailReason = document.getElementById("detailReason");
    const detailItemsBody = document.getElementById("detailItemsBody");
    const detailActionButtons = document.getElementById("detailActionButtons");
    const btnApprove = document.getElementById("btnApproveReq");
    const btnReject = document.getElementById("btnRejectReq");

    let requests = [];
    let selectedId = null;
    let currentFilter = "pending";

    function statusKey(trangThai) {
        if (trangThai === "DA_DUYET") return "approved";
        if (trangThai === "TU_CHOI") return "rejected";
        return "pending";
    }

    function renderDetail(id) {
        selectedId = id;
        const req = requests.find(r => r.maYeuCau === id);
        if (!req) {
            detailTitle.textContent = "Chọn yêu cầu để xem chi tiết";
            detailReason.textContent = "";
            detailItemsBody.innerHTML = `<tr><td colspan="3" style="color:#64748b;">Chưa chọn yêu cầu.</td></tr>`;
            detailActionButtons.style.display = "none";
            return;
        }

        detailTitle.textContent = `Chi tiết YC-${String(req.maYeuCau).padStart(4, "0")} (${req.soHoaDon})`;
        detailReason.textContent = `Lý do: ${req.lyDo || "Không có"} · Kho: ${req.maKho}`;
        detailItemsBody.innerHTML = req.items.map(item => `
            <tr>
                <td>${DT02.esc(item.maSP)}</td>
                <td class="text-right">${DT02.formatMoney(item.donGiaBan)}</td>
                <td class="text-right">${DT02.formatNumber(item.soLuongTra)}</td>
            </tr>
        `).join("");

        detailActionButtons.style.display = (req.trangThai === "CHO_DUYET") ? "flex" : "none";
    }

    function renderTable() {
        const filtered = requests.filter(r => currentFilter === "all" || statusKey(r.trangThai) === currentFilter);
        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; color:#64748b; padding:18px;">Không có yêu cầu nào ở trạng thái này.</td></tr>`;
            renderDetail(null);
            return;
        }

        if (!filtered.some(r => r.maYeuCau === selectedId)) {
            selectedId = filtered[0].maYeuCau;
        }

        tbody.innerHTML = filtered.map(r => `
            <tr class="clickable-row ${r.maYeuCau === selectedId ? "selected-row" : ""}" data-id="${r.maYeuCau}">
                <td class="fw-medium">YC-${String(r.maYeuCau).padStart(4, "0")}</td>
                <td>${r.loaiYeuCau === "HUY" ? "Hủy đơn" : "Đổi trả"}</td>
                <td>${DT02.esc(r.soHoaDon)}</td>
                <td>NV #${r.nguoiYeuCau}</td>
                <td>${DT02.formatDateShort(r.ngayYeuCau)}</td>
                <td>${DT02.statusBadge(r.trangThai)}</td>
            </tr>
        `).join("");

        tbody.querySelectorAll("tr[data-id]").forEach(row => {
            row.addEventListener("click", function () {
                tbody.querySelectorAll("tr").forEach(r => r.classList.remove("selected-row"));
                this.classList.add("selected-row");
                renderDetail(Number(this.dataset.id));
            });
        });

        renderDetail(selectedId);
    }

    async function loadRequests() {
        try {
            const rows = await DT02.get("/api/bao-cao/yeu-cau-doi-tra");
            const map = new Map();
            (rows || []).forEach(r => {
                if (!map.has(r.MaYeuCau)) {
                    map.set(r.MaYeuCau, {
                        maYeuCau: r.MaYeuCau,
                        maHoaDon: r.MaHoaDon,
                        soHoaDon: r.SoHoaDon,
                        maKho: r.MaKho,
                        loaiYeuCau: r.LoaiYeuCau,
                        trangThai: r.TrangThai,
                        lyDo: r.LyDo,
                        nguoiYeuCau: r.NguoiYeuCau,
                        ngayYeuCau: r.NgayYeuCau,
                        items: []
                    });
                }
                map.get(r.MaYeuCau).items.push({
                    maSP: r.MaSP,
                    soLuongTra: r.SoLuongTra,
                    donGiaBan: r.DonGiaBan,
                    tienHoan: r.TienHoan
                });
            });
            requests = [...map.values()];
            renderTable();
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="6" style="color:#dc2626; padding:18px;">Lỗi tải yêu cầu: ${DT02.esc(err.message)}</td></tr>`;
        }
    }

    filterTabs.forEach(tab => {
        tab.addEventListener("click", function () {
            filterTabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");
            currentFilter = this.getAttribute("data-filter");
            renderTable();
        });
    });

    async function handleDecision(dongY) {
        if (!selectedId) return;
        try {
            await DT02.post(`/api/ban-hang/yeu-cau-doi-tra/${selectedId}/duyet?dongY=${dongY}`);
            DT02.showToast(dongY ? "Đã duyệt yêu cầu đổi trả/hủy!" : "Đã từ chối yêu cầu!", "success");
            await loadRequests();
        } catch (_) {}
    }

    btnApprove.addEventListener("click", () => handleDecision(true));
    btnReject.addEventListener("click", () => handleDecision(false));

    await loadRequests();
});
