package com.dt02.banhang.khodachinhanh.exception;

import java.time.OffsetDateTime;

public record ApiErrorResponse(
        OffsetDateTime timestamp,
        int status,
        Integer sqlErrorCode,
        String message
) {
}
