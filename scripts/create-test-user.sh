#!/bin/bash
#
# Creates a test user and exercises the main v2 API calls.
# Usage: [DATABUNKER=http://localhost:3000] ./create-test-user.sh [API token]

XTOKEN=${1:-DEMO}
DATABUNKER=${DATABUNKER:-http://localhost:3000}
EMAIL="test@securitybunker.io"
PHONE="4444"
SESSION="84493d20-2ea5-11eb-86f0-2e04ce962524"
FAILED=0

command -v jq >/dev/null || { echo "jq is required"; exit 1; }
[ -n "$1" ] || echo "The API token is missing, using the DEMO API token"

# Calls a v2 API and stores the response in RESULT.
api() {
  RESULT=$(curl -k -s -X POST "$DATABUNKER/v2/$1" \
    -H "X-Bunker-Token: $XTOKEN" -H "Content-Type: application/json" -d "$2")
  STATUS=$(echo "$RESULT" | jq -r '.status // empty' 2>/dev/null)
}

# check <ok|error> <description> <API name> <JSON body>
check() {
  api "$3" "$4"
  if [ "$STATUS" = "$1" ]; then
    echo "PASS $2: $RESULT"
  else
    echo "FAIL $2 (expected $1): $RESULT"
    FAILED=$((FAILED + 1))
  fi
}

echo "== User"
api UserCreate '{"profile":{"first":"Test","last":"Account","email":"'$EMAIL'","phone":"'$PHONE'","custom":"alex","passportid":"123456789","status":"prospect"}}'
TOKEN=$(echo "$RESULT" | jq -r '.token // empty' 2>/dev/null)
if [ -z "$TOKEN" ]; then
  echo "User was not created, looking for an existing one. Result: $RESULT"
  api UserGet '{"mode":"email","identity":"'$EMAIL'"}'
  TOKEN=$(echo "$RESULT" | jq -r '.token // empty' 2>/dev/null)
fi
if [ -z "$TOKEN" ]; then
  echo "Failed to create or fetch the user: $RESULT"
  exit 1
fi
echo "User token is $TOKEN"
BYTOKEN='"mode":"token","identity":"'$TOKEN'"'
BYEMAIL='"mode":"email","identity":"'$EMAIL'"'
BYPHONE='"mode":"phone","identity":"'$PHONE'"'

check ok    "Get user by email"        UserGet '{'$BYEMAIL'}'
check ok    "Get user by custom index" UserGet '{"mode":"custom","identity":"alex"}'
check ok    "Update user by phone"     UserUpdate '{'$BYPHONE',"profile":{"first":"Test","last":"Updated"}}'
check error "Get a non-existing user"  UserGet '{"mode":"email","identity":"no-such-user@securitybunker.io"}'

echo "== Legal basis and processing activity"
# Remove leftovers of an interrupted run.
api ProcessingActivityDelete '{"activity":"test-share-with-sms-provider"}'
api LegalBasisDelete '{"brief":"test-send-sms"}'
LINK='{"activity":"test-share-with-sms-provider","brief":"test-send-sms"}'
check ok    "Create processing activity"      ProcessingActivityCreate '{"activity":"test-share-with-sms-provider","title":"send sms","script":"<script>alert(1);</script>","fulldesc":"full desc","applicableto":"empty"}'
check ok    "Create legal basis"              LegalBasisCreate '{"brief":"test-send-sms","status":"active","module":"login-page","fulldesc":"full","shortdesc":"short","basistype":"consent","requiredmsg":"required","requiredflag":true}'
check error "Link a non-existing legal basis" ProcessingActivityLinkLegalBasis '{"activity":"test-share-with-sms-provider","brief":"no-such-basis"}'
check ok    "Link legal basis"                ProcessingActivityLinkLegalBasis "$LINK"
check ok    "Link legal basis again"          ProcessingActivityLinkLegalBasis "$LINK"
check ok    "List processing activities"      ProcessingActivityListActivities '{}'
check ok    "Unlink legal basis"              ProcessingActivityUnlinkLegalBasis "$LINK"
check ok    "List legal basis objects"        LegalBasisListAgreements '{}'

echo "== Agreements"
check ok    "Accept agreement by token"          AgreementAccept '{'$BYTOKEN',"brief":"test-send-sms","agreementmethod":"api"}'
check ok    "Get agreement"                      AgreementGet '{'$BYTOKEN',"brief":"test-send-sms"}'
check ok    "List user agreements"               AgreementListUserAgreements '{'$BYTOKEN'}'
check ok    "Cancel agreement by phone"          AgreementCancel '{'$BYPHONE',"brief":"test-send-sms"}'
check ok    "Accept agreement by email"          AgreementAccept '{'$BYEMAIL',"brief":"test-send-sms","finaltime":"1d"}'
check error "Accept a non-existing legal basis"  AgreementAccept '{'$BYEMAIL',"brief":"no-such-basis"}'
check ok    "Revoke agreement for all users"     AgreementRevokeAll '{"brief":"test-send-sms"}'

echo "== App data and shared record"
api AppdataGet '{'$BYTOKEN',"appname":"shipping"}'
if [ "$STATUS" != "ok" ]; then
  check ok    "Create app data"          AppdataCreate '{'$BYTOKEN',"appname":"shipping","appdata":{"country":"UK","city":"London","address":"221B Baker Street","postcode":"12345","status":"new"}}'
fi
check ok    "Update app data"          AppdataUpdate '{'$BYTOKEN',"appname":"shipping","appdata":{"status":"delivered"}}'
check ok    "Get app data"             AppdataGet '{'$BYTOKEN',"appname":"shipping"}'
check ok    "List user app names"      AppdataListUserAppNames '{'$BYTOKEN'}'
check ok    "List all app names"       AppdataListAppNames '{}'
check ok    "Create shared record"     SharedRecordCreate '{'$BYTOKEN',"appname":"shipping","fields":"address"}'
RECORD=$(echo "$RESULT" | jq -r '.recorduuid // empty' 2>/dev/null)
SAVED_XTOKEN=$XTOKEN; XTOKEN=""
check ok    "Get shared record without an access token" SharedRecordGet '{"recorduuid":"'$RECORD'"}'
XTOKEN=$SAVED_XTOKEN

echo "== Sessions"
check ok    "Create session"           SessionUpsert '{"sessionuuid":"'$SESSION'","sessiondata":{"token":"'$TOKEN'","clientip":"1.1.1.1","x-forwarded-for":"2.2.2.2"},"slidingtime":"1h"}'
check ok    "Get session"              SessionGet '{"sessionuuid":"'$SESSION'"}'
check ok    "Update session"           SessionUpsert '{"sessionuuid":"'$SESSION'","sessiondata":{"token":"'$TOKEN'","clientip":"1.1.1.1","info":"updated"},"slidingtime":"1h"}'
check ok    "List sessions by phone"   SessionListUserSessions '{'$BYPHONE'}'
check ok    "Delete session"           SessionDelete '{"sessionuuid":"'$SESSION'"}'

echo "== Cleanup"
check ok    "Delete processing activity" ProcessingActivityDelete '{"activity":"test-share-with-sms-provider"}'
check ok    "Delete legal basis"         LegalBasisDelete '{"brief":"test-send-sms"}'

echo
if [ $FAILED -gt 0 ]; then
  echo "$FAILED check(s) failed"
  exit 1
fi
echo "All checks passed. Test user token: $TOKEN"
