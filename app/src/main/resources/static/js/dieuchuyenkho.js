document.addEventListener("DOMContentLoaded", async function () {
    const stepTabs = document.querySelectorAll("#transferStepTabs .filter-tab");
    const codeInput = document.getElementById("transferCode");
    const fromSelect = document.getElementById("transferFromWarehouse");
    const toSelect = document.getElementById("transferToWarehouse");
    const dateInput = document.getElementById("transferDate");
    const tbody = document.querySelector("#transferItemsTable tbody");
    const hintEl = document.getElementById("transferStepHint");
    const btnAction = document.getElementById("btnConfirmReceive");
    const btnSaveDraft = document.getElementById("btnSaveDraft");
    const btnSubmitApproval = document.getElementById("btnSubmitApproval");

    if (dateInput) dateInput.value = new Date().toISOString().slice(0, 10);

    let allTransfers = [];
    let allProducts = [];
    let myWarehouses = [];
    let allWarehouses = [];
    let selectedTransfer = null;
    let currentMaPhieuDC = null;

    function statusToStep(st) {
        if (st === "NHAP") return "draft";
        if (st === "CHO_DUYET" || st === "DA_DUYET") return "pending";
        if (st === "DANG_VAN_CHUYEN") return "shipping";
        return "completed";
    }

    function renderCreateMode() {
        selectedTransfer = null;
        currentMaPhieuDC = null;
        codeInput.value = "(Tạo phiếu mới)";
        codeInput.readOnly = true;
        tbody.innerHTML = "";
        const sample = allProducts.slice(0, 3);
        sample.forEach(p => {
            const tr = document.createElement("tr");
            tr.innerHTML = `
                <td class="fw-medium">${DT02.esc(p.maSP)}</td>
                <td>${DT02.esc(p.tenSP)}</td>
                <td class="text-right"><input type="number" class="qty-table-input dc-qty" data-masp="${DT02.esc(p.maSP)}" min="0" step="1" value="0"></td>
                <td class="text-right text-muted">—</td>
                <td class="text-right text-muted">—</td>
                <td class="text-muted" style="padding-left:16px;">Nhập SL > 0 để đưa vào phiếu</td>
            `;
            tbody.appendChild(tr);
        });
        hintEl.textContent = "Chế độ lập phiếu mới: chọn kho xuất, kho nhận, nhập SL xuất rồi bấm Lưu nháp / Gửi duyệt.";
        btnAction.style.display = "none";
    }

    async function renderTransferDetail(dc) {
        selectedTransfer = dc;
        codeInput.value = dc.SoChungTu;
        codeInput.readOnly = true;
        if (fromSelect.querySelector(`option[value="${dc.MaKho}"]`)) fromSelect.value = dc.MaKho;
        if (toSelect.querySelector(`option[value="${dc.MaKhoNhan}"]`)) toSelect.value = dc.MaKhoNhan;

        try {
            const items = await DT02.get(`/api/bao-cao/chung-tu/DC/${dc.MaPhieu}`);
            tbody.innerHTML = (items || []).map(it => {
                const isShipping = dc.TrangThai === "DANG_VAN_CHUYEN";
                return `
                    <tr>
                        <td class="fw-medium">${DT02.esc(it.MaSP)}</td>
                        <td>${DT02.esc(it.TenSP)}</td>
                        <td class="text-right">${DT02.formatNumber(it.SoLuong)}</td>
                        <td class="text-right">
                            ${isShipping
                                ? `<input type="number" class="qty-table-input dc-recv" data-masp="${DT02.esc(it.MaSP)}" min="0" max="${it.SoLuong}" value="${it.SoLuong}">`
                                : (it.SoLuongNhan != null ? DT02.formatNumber(it.SoLuongNhan) : "Chưa nhận")}
                        </td>
                        <td class="text-right">${it.ChenhLech != null ? DT02.formatNumber(it.ChenhLech) : "—"}</td>
                        <td style="padding-left:16px;">
                            ${isShipping
                                ? `<input type="text" class="qty-table-input dc-reason" data-masp="${DT02.esc(it.MaSP)}" style="width:160px;" placeholder="Lý do nếu nhận thiếu">`
                                : DT02.esc(it.LyDo || "—")}
                        </td>
                    </tr>
                `;
            }).join("");
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="6" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }

        if (dc.TrangThai === "DA_DUYET") {
            hintEl.textContent = `Phiếu ${dc.SoChungTu} (${dc.MaKho} → ${dc.MaKhoNhan}) đã được QL kho xuất duyệt. NV kho xuất hàng để trừ tồn kho xuất.`;
            btnAction.textContent = "Xuất hàng đi (DIEU_CHUYEN_RA)";
            btnAction.dataset.mode = "xuat";
            btnAction.style.display = "inline-flex";
        } else if (dc.TrangThai === "DANG_VAN_CHUYEN") {
            hintEl.textContent = `Phiếu ${dc.SoChungTu} (${dc.MaKho} → ${dc.MaKhoNhan}) đang vận chuyển. QL kho nhận xác nhận nhận hàng để cộng tồn kho nhận.`;
            btnAction.textContent = "Xác nhận nhận hàng (DIEU_CHUYEN_VAO)";
            btnAction.dataset.mode = "nhan";
            btnAction.style.display = "inline-flex";
        } else {
            hintEl.textContent = `Phiếu ${dc.SoChungTu} (${dc.MaKho} → ${dc.MaKhoNhan}) — Trạng thái: ${dc.TrangThai}`;
            btnAction.style.display = "none";
        }
    }

    function showStep(step) {
        stepTabs.forEach(t => t.classList.toggle("active", t.dataset.step === step));
        const match = allTransfers.find(dc => statusToStep(dc.TrangThai) === step);
        if (step === "draft" && !match) {
            renderCreateMode();
        } else if (match) {
            renderTransferDetail(match);
        } else {
            renderCreateMode();
            hintEl.textContent = `Chưa có phiếu điều chuyển nào ở bước "${step}". Bạn có thể tạo phiếu mới ngay tại đây.`;
        }
    }

    stepTabs.forEach(tab => tab.addEventListener("click", () => showStep(tab.dataset.step)));

    async function saveDraftTransfer() {
        const maKhoXuat = fromSelect.value;
        const maKhoNhan = toSelect.value;
        if (!maKhoXuat || !maKhoNhan || maKhoXuat === maKhoNhan) {
            DT02.showToast("Kho xuất và kho nhận phải khác nhau.", "error");
            return null;
        }
        const items = [];
        tbody.querySelectorAll("input.dc-qty").forEach(inp => {
            const sl = Number(inp.value || 0);
            if (sl > 0) items.push({ MaSP: inp.dataset.masp, SoLuong: sl });
        });
        if (items.length === 0) {
            DT02.showToast("Vui lòng nhập số lượng xuất > 0 cho ít nhất 1 sản phẩm (ở tab Nháp).", "error");
            return null;
        }
        if (!currentMaPhieuDC) {
            const created = await DT02.post("/api/dieu-chuyen", { maKhoXuat, maKhoNhan });
            currentMaPhieuDC = created.maPhieuDC;
            codeInput.value = `DC #${currentMaPhieuDC}`;
        }
        await DT02.post(`/api/dieu-chuyen/${currentMaPhieuDC}/chi-tiet`, {
            chiTietJson: JSON.stringify(items)
        });
        return currentMaPhieuDC;
    }

    btnSaveDraft.addEventListener("click", async () => {
        try {
            const id = await saveDraftTransfer();
            if (id) DT02.showToast(`Đã lưu nháp phiếu điều chuyển #${id}!`, "success");
        } catch (_) {}
    });

    btnSubmitApproval.addEventListener("click", async () => {
        try {
            const id = selectedTransfer && selectedTransfer.TrangThai === "NHAP"
                ? selectedTransfer.MaPhieu
                : await saveDraftTransfer();
            if (!id) return;
            await DT02.post(`/api/dieu-chuyen/${id}/gui-duyet`);
            DT02.showToast(`Đã gửi duyệt phiếu điều chuyển #${id}!`, "success");
            currentMaPhieuDC = null;
            await reloadTransfers("pending");
        } catch (_) {}
    });

    btnAction.addEventListener("click", async () => {
        if (!selectedTransfer) return;
        const mode = btnAction.dataset.mode;
        try {
            if (mode === "xuat") {
                await DT02.post(`/api/dieu-chuyen/${selectedTransfer.MaPhieu}/xuat-hang`);
                DT02.showToast(`Đã xuất hàng phiếu ${selectedTransfer.SoChungTu} (Đang vận chuyển)!`, "success");
                await reloadTransfers("shipping");
            } else if (mode === "nhan") {
                const payload = [];
                tbody.querySelectorAll("input.dc-recv").forEach(inp => {
                    const maSP = inp.dataset.masp;
                    const reasonInp = tbody.querySelector(`input.dc-reason[data-masp="${maSP}"]`);
                    payload.push({
                        MaSP: maSP,
                        SoLuongNhan: Number(inp.value || 0),
                        LyDoChenhLech: reasonInp ? reasonInp.value.trim() : null
                    });
                });
                await DT02.post(`/api/dieu-chuyen/${selectedTransfer.MaPhieu}/nhan-hang`, {
                    chiTietJson: JSON.stringify(payload)
                });
                DT02.showToast(`Đã xác nhận nhận hàng phiếu ${selectedTransfer.SoChungTu} (Hoàn tất)!`, "success");
                await reloadTransfers("completed");
            }
        } catch (_) {}
    });

    async function reloadTransfers(defaultStep) {
        allTransfers = await DT02.get("/api/bao-cao/chung-tu?loai=DC");
        showStep(defaultStep || "shipping");
    }

    try {
        const [me, khoList, spList, dcList] = await Promise.all([
            DT02.me(),
            DT02.get("/api/danh-muc/kho"),
            DT02.get("/api/danh-muc/san-pham"),
            DT02.get("/api/bao-cao/chung-tu?loai=DC")
        ]);
        myWarehouses = me.warehouses || [];
        allWarehouses = khoList || [];
        allProducts = spList || [];
        allTransfers = dcList || [];

        const fromList = myWarehouses.length > 0 ? myWarehouses : allWarehouses.map(k => ({ MaKho: k.maKho, TenKho: k.tenKho }));
        fromSelect.innerHTML = fromList.map(w => `<option value="${DT02.esc(w.MaKho)}">${DT02.esc(w.MaKho)} – ${DT02.esc(w.TenKho)}</option>`).join("");
        toSelect.innerHTML = allWarehouses.map(k => `<option value="${DT02.esc(k.maKho)}">${DT02.esc(k.maKho)} – ${DT02.esc(k.tenKho)}</option>`).join("");
        if (allWarehouses.length > 1) toSelect.selectedIndex = 1;

        const firstShipping = allTransfers.find(d => d.TrangThai === "DANG_VAN_CHUYEN");
        showStep(firstShipping ? "shipping" : (allTransfers.length > 0 ? statusToStep(allTransfers[0].TrangThai) : "draft"));
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="6" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
    }
});
