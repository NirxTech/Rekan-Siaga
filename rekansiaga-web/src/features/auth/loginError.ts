type AuthLoginError = { status?: number | null } | null | undefined

export function loginErrorMessage(error: AuthLoginError): string {
  if (error?.status === 429) {
    return 'Terlalu banyak percobaan masuk. Tunggu beberapa saat sebelum mencoba kembali.'
  }

  return 'Login gagal. Periksa kredensial atau coba kembali.'
}
