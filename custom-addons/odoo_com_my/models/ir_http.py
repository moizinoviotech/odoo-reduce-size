import logging

from odoo import models
from odoo.http import request
from odoo.http.session import logout, save_session

_logger = logging.getLogger(__name__)

_LOCAL_ADDRS = {"127.0.0.1", "::1"}
_DEFAULT_LOGIN = "moiz@inoviotech.com"
# These pages must keep showing their forms so a real sign-in (or sign-up)
# is possible: never auto-login on them.
_FORM_PAGES = (
    "/web/login",
    "/web/signup",
    "/web/reset_password",
    "/web/forgot_password",
)


class IrHttp(models.AbstractModel):
    """Sign local requests in automatically.

    This copy runs on the user's own machine (127.0.0.1 only), so opening a
    backend URL such as /odoo/discuss should not ask for a password. Remote
    addresses are never auto-signed-in.
    """

    _inherit = "ir.http"

    @classmethod
    def _authenticate(cls, endpoint):
        try:
            path = request.httprequest.path or ""
            if path == "/web/login" and request.session.uid is not None:
                # Opening the sign-in page must always show the id/password
                # form (e.g. to switch user), never bounce straight inside.
                logout(request.session, keep_db=True)
            elif (
                request.session.uid is None
                and request.db
                and request.httprequest.remote_addr in _LOCAL_ADDRS
                and not path.startswith(_FORM_PAGES)
            ):
                cls._local_auto_login()
        except Exception:
            _logger.warning("local auto-login failed", exc_info=True)
        return super()._authenticate(endpoint)

    @classmethod
    def _local_auto_login(cls):
        Users = request.env["res.users"].sudo()
        user = Users.search(
            [("login", "=", _DEFAULT_LOGIN), ("active", "=", True)], limit=1
        )
        if not user:
            user = Users.search(
                [("share", "=", False), ("active", "=", True), ("id", "!=", 1)],
                limit=1,
            )
        if not user:
            return
        request.session.uid = user.id
        request.session.login = user.login
        request.session.db = request.db
        request.session.session_token = user._compute_session_token(
            request.session.sid
        )
        save_session(request, request.env)
