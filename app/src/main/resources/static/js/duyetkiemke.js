document.addEventListener("DOMContentLoaded", async function () {
    const listTbody = document.querySelector("#auditListTable tbody");
    const detailTitle = document.getElementById("auditDetailTitle");
    const detailTbody = document.querySelector("#auditDetailTable tbody");
    const detailActions = document.getElementById("auditDetailActions");
    const btnApprove = document.getElementById("btnApproveAudit");
    const btnReject = document.getElementById("btnRejectAudit");

    let audits = [];
    let selectedAudit = null;

    async function selectAudit(audit) {
        selectedAudit = audit;
        if (!audit) {
            detailTitle.textContent = "Chọn phiếu kiểm kê";
            detailTbody.innerHTML = `<tr><td colspan="4" style="color:#64748b;">Chưa có phiếu kiểm kê.</td></tr>`;
            detailActions.style.display = "none";
            return;
        }
        detailTitle.textContent = `Chi tiết ${audit.SoChungTu} (${audit.MaKho})`;
        detailActions.style.display = (audit.TrangThai === "CHO_DUYET") ? "flex" : "none";
        try {
            const items = await DT02.get(`/api/bao-cao/chung-tu/KK/${audit.MaPhieu}`);
            if (!items || items.length === 0) {
                detailTbody.innerHTML = `<tr><td colspan="4" style="color:#64748b;">Không có dòng kiểm kê.</td></tr>`;
                return;
            }
            detailTbody.innerHTML = items.map(it => {
                const diff = Number(it.ChenhLech || 0);
                const cls = diff < 0 ? "text-red" : (diff > 0 ? "text-green" : "text-muted");
                const diffText = diff > 0 ? `+${DT02.formatNumber(diff)}` : DT02.formatNumber(diff);
                return `
                    <tr>
                        <td>${DT02.esc(it.TenSP)} <small style="color:#64748b;">(${DT02.esc(it.MaSP)})</small></td>
                        <td class="text-right">${DT02.formatNumber(it.SoLuong)}</td>
                        <td class="text-right">${it.SoLuongThucTe != null ? DT02.formatNumber(it.SoLuongThucTe) : "—"}</td>
                        <td class="text-right ${cls}">${diffText}</td>
                    </tr>
                `;
            }).join("");
        } catch (err) {
            detailTbody.innerHTML = `<tr><td colspan="4" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    async function load() {
        try {
            audits = await DT02.get("/api/bao-cao/chung-tu?loai=KK");
            if (!audits || audits.length === 0) {
                listTbody.innerHTML = `<tr><td colspan="5" style="text-align:center; color:#64748b; padding:18px;">Chưa có phiếu kiểm kê nào.</td></tr>`;
                await selectAudit(null);
                return;
            }
            if (!selectedAudit || !audits.some(a => a.MaPhieu === selectedAudit.MaPhieu)) {
                selectedAudit = audits[0];
            } else {
                selectedAudit = audits.find(a => a.MaPhieu === selectedAudit.MaPhieu);
            }

            listTbody.innerHTML = audits.map(a => `
                <tr class="clickable-row ${a.MaPhieu === selectedAudit.MaPhieu ? "selected-row" : ""}" data-id="${a.MaPhieu}">
                    <td class="fw-medium">${DT02.esc(a.SoChungTu)}</td>
                    <td>${DT02.esc(a.MaKho)}</td>
                    <td>NV #${a.NguoiLap}</td>
                    <td>${DT02.formatDateShort(a.NgayLap)}</td>
                    <td>${DT02.statusBadge(a.TrangThai)}</td>
                </tr>
            `).join("");

            listTbody.querySelectorAll("tr[data-id]").forEach(row => {
                row.addEventListener("click", function () {
                    listTbody.querySelectorAll("tr").forEach(r => r.classList.remove("selected-row"));
                    this.classList.add("selected-row");
                    const found = audits.find(a => String(a.MaPhieu) === this.dataset.id);
                    selectAudit(found);
                });
            });

            await selectAudit(selectedAudit);
        } catch (err) {
            listTbody.innerHTML = `<tr><td colspan="5" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    async function decide(dongY) {
        if (!selectedAudit) return;
        try {
            await DT02.post(`/api/kiem-ke/${selectedAudit.MaPhieu}/duyet?dongY=${dongY}`);
            DT02.showToast(dongY ? "Đã duyệt kiểm kê và cân bằng tồn kho!" : "Đã từ chối phiếu kiểm kê!", "success");
            await load();
        } catch (_) {}
    }

    btnApprove.addEventListener("click", () => decide(true));
    btnReject.addEventListener("click", () => decide(false));

    await load();
});
