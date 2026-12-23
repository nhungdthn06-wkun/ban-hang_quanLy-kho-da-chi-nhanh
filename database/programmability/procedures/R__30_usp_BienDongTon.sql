-- procedures/R__30_usp_BienDongTon.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- LÕI TỒN KHO. Mọi thay đổi TonKho đều đi qua thủ tục này và ghi sổ GiaoDichTonKho.
-- BR01: UPDATE có điều kiện "SoLuongTon + @SoLuong >= 0" là một thao tác nguyên tử.
--   Hai giao dịch cùng trừ một dòng: giao dịch sau phải chờ khóa X của giao dịch trước,
--   khi được chạy thì điều kiện được đánh giá lại trên giá trị MỚI, nên không thể bán quá số còn lại.
-- Ứng dụng KHÔNG được gọi trực tiếp thủ tục này (không GRANT cho r_UngDung);
-- chỉ các thủ tục nghiệp vụ bên dưới gọi nó (ownership chaining).
CREATE OR ALTER PROCEDURE dbo.usp_BienDongTon
    @MaSP          NVARCHAR(30),
    @MaKho         NVARCHAR(10),
    @SoLuong       DECIMAL(18,3),     -- dương = tăng, âm = giảm
    @LoaiGiaoDich  NVARCHAR(20),
    @MaChungTu     NVARCHAR(30),
    @NguoiThucHien INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @SoDu DECIMAL(18,3), @Msg NVARCHAR(400);

    IF @SoLuong = 0 RETURN;

    UPDATE dbo.TonKho WITH (ROWLOCK)
    SET @SoDu = SoLuongTon = SoLuongTon + @SoLuong,   -- cập nhật và lấy số dư mới trong cùng một lệnh
        NgayCapNhat = SYSDATETIME()
    WHERE MaSP = @MaSP AND MaKho = @MaKho
      AND SoLuongTon + @SoLuong >= 0;                 -- kiểm tra và cập nhật cùng lúc

    IF @@ROWCOUNT = 0
    BEGIN
        -- Giảm tồn mà không cập nhật được: thiếu hàng hoặc kho chưa có sản phẩm này
        IF @SoLuong < 0
        BEGIN
            SET @Msg = CONCAT(N'BR01: Không đủ tồn kho cho ', @MaSP, N' tại ', @MaKho,
                              N' (cần ', -@SoLuong, N').');
            THROW 50001, @Msg, 1;
        END;

        -- Tăng tồn: lúc UPDATE ở trên chưa có dòng TonKho. UPDLOCK + HOLDLOCK khóa khoảng khóa (MaSP, MaKho)
        -- tới hết giao dịch, nên hai phiên cùng tăng tồn sẽ lần lượt đi qua đoạn này.
        IF EXISTS (SELECT 1 FROM dbo.TonKho WITH (UPDLOCK, HOLDLOCK) WHERE MaSP = @MaSP AND MaKho = @MaKho)
            -- Phiên khác vừa tạo dòng này trong lúc ta chờ khóa: cộng thêm vào
            UPDATE dbo.TonKho
            SET @SoDu = SoLuongTon = SoLuongTon + @SoLuong,
                NgayCapNhat = SYSDATETIME()
            WHERE MaSP = @MaSP AND MaKho = @MaKho;
        ELSE
        BEGIN
            INSERT INTO dbo.TonKho (MaSP, MaKho, SoLuongTon) VALUES (@MaSP, @MaKho, @SoLuong);
            SET @SoDu = @SoLuong;
        END;
    END;

    INSERT INTO dbo.GiaoDichTonKho (MaSP, MaKho, LoaiGiaoDich, SoLuongThayDoi, SoDuSau, MaChungTu, NguoiThucHien)
    VALUES (@MaSP, @MaKho, @LoaiGiaoDich, @SoLuong, @SoDu, @MaChungTu, @NguoiThucHien);
END;
GO
