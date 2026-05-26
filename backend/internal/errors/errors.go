// Package apierr defines the standard API error response format and helpers.
// All HTTP 4xx and 5xx responses must use Write to produce a consistent envelope.
//
// Standard error envelope (docs/project_context.md §7):
//
//	{
//	  "error": {
//	    "code":       "ERROR_CODE",
//	    "message":    "Human-readable message.",
//	    "request_id": "req_...",
//	    "details":    {}
//	  }
//	}
package apierr

import (
	"encoding/json"
	"net/http"
)

// Stable error code constants. A given code must never change meaning.
// Extend this list; do not rename existing constants.
const (
	CodeValidationFailed     = "VALIDATION_FAILED"
	CodeUnauthorized         = "AUTH_UNAUTHORIZED"
	CodeForbidden            = "AUTH_FORBIDDEN"
	CodeNotFound             = "RESOURCE_NOT_FOUND"
	CodeIdempotencyConflict  = "IDEMPOTENCY_CONFLICT"
	CodePaymentAlreadyFinal  = "PAYMENT_ALREADY_FINAL"
	CodeKYCRequired          = "KYC_REQUIRED"        // user has not started KYC
	CodeKYCNotVerified       = "KYC_NOT_VERIFIED"     // KYC attempted but not yet approved
	CodeKYCAlreadyVerified   = "KYC_ALREADY_VERIFIED"
	CodeKYCLimitExceeded     = "KYC_LIMIT_EXCEEDED"
	CodeWalletNotFound       = "WALLET_NOT_FOUND"
	CodeWalletSuspended      = "WALLET_SUSPENDED"
	CodeInsufficientFunds    = "PAYMENT_INSUFFICIENT_FUNDS"
	CodePaymentNotFound      = "PAYMENT_NOT_FOUND"    // more specific than RESOURCE_NOT_FOUND
	CodeDailyLimitExceeded   = "DAILY_LIMIT_EXCEEDED"
	CodeMonthlyLimitExceeded = "MONTHLY_LIMIT_EXCEEDED"
	CodeSelfTransfer         = "SELF_TRANSFER_NOT_ALLOWED"
	CodeRecipientNotFound    = "RECIPIENT_NOT_FOUND"
	CodeMerchantNotFound     = "MERCHANT_NOT_FOUND"
	CodeMerchantInactive     = "MERCHANT_INACTIVE"    // merchant exists but is suspended
	CodeRefundExceedsOrig    = "REFUND_EXCEEDS_ORIGINAL"
	CodeNotRefundable        = "PAYMENT_NOT_REFUNDABLE"
	CodeRateLimited          = "RATE_LIMITED"
	CodeNotImplemented       = "NOT_IMPLEMENTED"
	CodeLedgerUnavailable    = "LEDGER_UNAVAILABLE"
	CodeInternalError        = "INTERNAL_ERROR"
)

// APIError is the body of every error response.
// request_id is included so clients can correlate errors with server logs.
type APIError struct {
	Code      string `json:"code"`
	Message   string `json:"message"`
	RequestID string `json:"request_id"`
	Details   any    `json:"details,omitempty"`
}

// errorEnvelope wraps APIError in the standard outer object.
type errorEnvelope struct {
	Error APIError `json:"error"`
}

// Write serialises err as JSON and writes it to w with the given HTTP status.
// The Content-Type header is set to application/json.
func Write(w http.ResponseWriter, statusCode int, err APIError) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(statusCode)
	_ = json.NewEncoder(w).Encode(errorEnvelope{Error: err})
}

// New constructs an APIError with the given code, message, and request ID.
func New(code, message, requestID string) APIError {
	return APIError{
		Code:      code,
		Message:   message,
		RequestID: requestID,
	}
}

// WithDetails attaches optional machine-readable details. Never include secrets or PII.
func (e APIError) WithDetails(details any) APIError {
	e.Details = details
	return e
}

// Internal returns a generic 500 error safe to show to end users.
func Internal(requestID string) APIError {
	return APIError{
		Code:      CodeInternalError,
		Message:   "An unexpected error occurred. Please try again.",
		RequestID: requestID,
	}
}

// NotFound returns a 404 error.
func NotFound(requestID string) APIError {
	return New(CodeNotFound, "The requested resource was not found.", requestID)
}

// Unauthorized returns a 401 error.
func Unauthorized(requestID string) APIError {
	return New(CodeUnauthorized, "Authentication is required.", requestID)
}

// Forbidden returns a 403 error.
func Forbidden(requestID string) APIError {
	return New(CodeForbidden, "You do not have permission to perform this action.", requestID)
}

// NotImplemented returns a 501 error for stub routes.
func NotImplemented(requestID string) APIError {
	return New(CodeNotImplemented, "This endpoint is not yet implemented.", requestID)
}
