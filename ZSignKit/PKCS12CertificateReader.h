#ifndef SWIFTIPA_PKCS12_CERTIFICATE_READER_H
#define SWIFTIPA_PKCS12_CERTIFICATE_READER_H

#include <limits.h>
#include <stddef.h>
#include <openssl/pkcs12.h>

// Read the leaf certificate only. Do not import identities into the Keychain.
static inline X509 *SwiftIPAReadPKCS12Certificate(
    const unsigned char *bytes, size_t length, const char *password
) {
    if (!bytes || length == 0 || length > (size_t)LONG_MAX || !password) return NULL;

    const unsigned char *cursor = bytes;
    PKCS12 *container = d2i_PKCS12(NULL, &cursor, (long)length);
    if (!container) return NULL;

    EVP_PKEY *key = NULL;
    X509 *certificate = NULL;
    if (cursor != bytes + length ||
        PKCS12_mac_present(container) != 1 ||
        PKCS12_verify_mac(container, password, -1) != 1 ||
        PKCS12_parse(container, password, &key, &certificate, NULL) != 1 ||
        !key || !certificate || X509_check_private_key(certificate, key) != 1) {
        X509_free(certificate);
        certificate = NULL;
    }
    EVP_PKEY_free(key);
    PKCS12_free(container);
    return certificate;
}

#endif
