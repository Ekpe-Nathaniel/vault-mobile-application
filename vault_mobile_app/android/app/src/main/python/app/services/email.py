from __future__ import annotations

import asyncio
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText

import structlog

from app.core.config import get_settings

logger = structlog.get_logger()

_BASE_TEMPLATE = """
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
body {{ margin:0; padding:0; background-color:#0A0E1A; font-family:'Segoe UI',Helvetica,Arial,sans-serif; }}
.container {{ max-width:560px; margin:0 auto; padding:32px 24px; }}
.card {{ background:#111827; border-radius:16px; padding:40px 32px; border:1px solid #374151; }}
.header {{ text-align:center; margin-bottom:32px; }}
.logo {{ display:inline-block; width:64px; height:64px; border-radius:50%; background:linear-gradient(135deg,#7C3AED,#06B6D4); line-height:64px; font-size:28px; color:#fff; font-weight:800; }}
.title {{ color:#FFFFFF; font-size:24px; font-weight:700; margin:24px 0 8px; text-align:center; }}
.subtitle {{ color:#9CA3AF; font-size:15px; text-align:center; line-height:1.6; }}
.message {{ color:#D1D5DB; font-size:14px; line-height:1.7; margin:24px 0; }}
.btn {{ display:block; width:100%; max-width:320px; margin:28px auto; padding:14px 24px; background:linear-gradient(135deg,#7C3AED,#6D28D9); color:#fff; text-decoration:none; border-radius:12px; font-size:16px; font-weight:600; text-align:center; }}
.code {{ background:#1F2937; border:1px solid #374151; border-radius:8px; padding:16px; font-family:'Courier New',monospace; font-size:20px; color:#8B5CF6; text-align:center; letter-spacing:4px; margin:20px 0; }}
.divider {{ border:0; border-top:1px solid #374151; margin:28px 0; }}
.footer {{ text-align:center; color:#6B7280; font-size:12px; line-height:1.6; }}
.warning {{ color:#F59E0B; font-size:13px; text-align:center; margin-top:16px; }}
</style>
</head>
<body>
<div class="container">
<div class="card">
{content}
<hr class="divider">
<div class="footer">
<p><strong>VAULT</strong> &mdash; Secure Steganography Platform</p>
<p>This is a security-sensitive email. Do not forward or share.</p>
<p>&copy; {year} VAULT. All rights reserved.</p>
</div>
</div>
</div>
</body>
</html>
"""

_VERIFICATION_CONTENT = """
<div class="header"><div class="logo">V</div></div>
<h1 class="title">Verify Your Email</h1>
<p class="subtitle">Welcome to VAULT. Confirm your email address to secure your account.</p>
<div class="message">
<p>Use the verification code below to complete your registration:</p>
<div class="code">{token}</div>
<p>This code expires in <strong>24 hours</strong>.</p>
</div>
<p class="warning">If you did not create an account, please ignore this email.</p>
"""

_PASSWORD_RESET_CONTENT = """
<div class="header"><div class="logo">V</div></div>
<h1 class="title">Password Reset Request</h1>
<p class="subtitle">We received a request to reset your VAULT account password.</p>
<div class="message">
<p>Use the code below to reset your password:</p>
<div class="code">{token}</div>
<p>This code expires in <strong>1 hour</strong>.</p>
<p>If this wasn't you, secure your account immediately by changing your password.</p>
</div>
<p class="warning">Never share this code with anyone. VAULT staff will never ask for it.</p>
"""

_WELCOME_CONTENT = """
<div class="header"><div class="logo">V</div></div>
<h1 class="title">Welcome to VAULT</h1>
<p class="subtitle">Your secure vault is now ready.</p>
<div class="message">
<p>Hi <strong>{username}</strong>,</p>
<p>Your account has been created successfully. You can now:</p>
<ul style="color:#D1D5DB; line-height:2;">
<li>Encrypt and hide sensitive data inside images</li>
<li>Store credentials, notes, and chat logs securely</li>
<li>Decode hidden messages from steganographic images</li>
</ul>
</div>
"""


async def _send_email(to_email: str, subject: str, html_body: str) -> bool:
    settings = get_settings()
    def _send_sync():
        msg = MIMEMultipart("alternative")
        msg["From"] = f"VAULT <{settings.SMTP_FROM}>"
        msg["To"] = to_email
        msg["Subject"] = subject
        msg.attach(MIMEText(html_body, "html", "utf-8"))

        with smtplib.SMTP(settings.SMTP_HOST, settings.SMTP_PORT, timeout=15) as server:
            server.ehlo()
            if settings.SMTP_PORT != 25:
                server.starttls()
                server.ehlo()
            if settings.SMTP_USER and settings.SMTP_PASSWORD:
                server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
            server.sendmail(settings.SMTP_FROM, to_email, msg.as_string())
    try:
        await asyncio.to_thread(_send_sync)
        logger.info("email_sent", to=to_email, subject=subject)
        return True
    except smtplib.SMTPException as e:
        logger.error("email_send_failed", to=to_email, error=str(e))
        return False
    except Exception as e:
        logger.error("email_unexpected_error", to=to_email, error=str(e))
        return False


def _wrap_template(content: str) -> str:
    from datetime import datetime, timezone
    year = datetime.now(timezone.utc).year
    return _BASE_TEMPLATE.format(content=content, year=year)


async def send_verification_email(email: str, token: str, username: str = "") -> bool:
    settings = get_settings()
    if settings.ENVIRONMENT == "development":
        logger.info("dev_email_verification", email=email, token=token)
        return True
    html = _wrap_template(_VERIFICATION_CONTENT.format(token=token))
    return await _send_email(email, "VAULT - Verify Your Email Address", html)


async def send_password_reset_email(email: str, token: str) -> bool:
    settings = get_settings()
    if settings.ENVIRONMENT == "development":
        logger.info("dev_password_reset", email=email, token=token)
        return True
    html = _wrap_template(_PASSWORD_RESET_CONTENT.format(token=token))
    return await _send_email(email, "VAULT - Password Reset Request", html)


async def send_welcome_email(email: str, username: str) -> bool:
    settings = get_settings()
    if settings.ENVIRONMENT == "development":
        logger.info("dev_welcome_email", email=email, username=username)
        return True
    html = _wrap_template(_WELCOME_CONTENT.format(username=username))
    return await _send_email(email, "Welcome to VAULT", html)
