/**
 * HTTP client for the stats provider. Uses the NFL_Stats_API Named Credential so no secrets live in code.
 * Retries on HTTP 429 and 5xx and fails clearly on malformed payloads.
 */
public with sharing class NflStatsApiClient {
    public static final String NAMED_CREDENTIAL = 'callout:NFL_Stats_API';
    public static final Integer MAX_ATTEMPTS = 3;
    private static final Integer TIMEOUT_MS = 30000;
    private static final Integer HTTP_TOO_MANY_REQUESTS = 429;
    private static final Integer HTTP_SERVER_ERROR_MIN = 500;
    private static final Integer HTTP_OK_MIN = 200;
    private static final Integer HTTP_OK_MAX = 299;

    /**
     * Calls a GET endpoint that returns a JSON array.
     * @param path Path relative to the Named Credential URL, starting with a slash
     * @return the parsed array elements, empty when the payload is empty
     * @throws NflStatsException on non-retryable HTTP errors, exhausted retries or malformed JSON
     */
    public List<Map<String, Object>> getArray(String path) {
        if (String.isBlank(path)) {
            throw new NflStatsException('A request path is required.');
        }
        HttpResponse response = sendWithRetry(path);
        return parseArray(response.getBody());
    }

    private HttpResponse sendWithRetry(String path) {
        HttpResponse response;
        for (Integer attempt = 1; attempt <= MAX_ATTEMPTS; attempt++) {
            HttpRequest request = new HttpRequest();
            request.setEndpoint(NAMED_CREDENTIAL + path);
            request.setMethod('GET');
            request.setHeader('Accept', 'application/json');
            request.setTimeout(TIMEOUT_MS);
            response = new Http().send(request);
            Integer status = response.getStatusCode();
            if (status >= HTTP_OK_MIN && status <= HTTP_OK_MAX) {
                return response;
            }
            Boolean retryable = status == HTTP_TOO_MANY_REQUESTS || status >= HTTP_SERVER_ERROR_MIN;
            if (!retryable) {
                throw new NflStatsException('Provider request failed with HTTP ' + status + ' for ' + path);
            }
        }
        throw new NflStatsException(
            'Provider request failed after ' + MAX_ATTEMPTS + ' attempts with HTTP ' + response.getStatusCode() + ' for ' + path
        );
    }

    private List<Map<String, Object>> parseArray(String body) {
        List<Map<String, Object>> rows = new List<Map<String, Object>>();
        if (String.isBlank(body)) {
            return rows;
        }
        Object parsed;
        try {
            parsed = JSON.deserializeUntyped(body);
        } catch (JSONException e) {
            throw new NflStatsException('Provider returned malformed JSON.', e);
        }
        if (!(parsed instanceof List<Object>)) {
            throw new NflStatsException('Provider returned an unexpected payload shape, expected a JSON array.');
        }
        for (Object element : (List<Object>) parsed) {
            if (!(element instanceof Map<String, Object>)) {
                throw new NflStatsException('Provider returned an array element that is not a JSON object.');
            }
            rows.add((Map<String, Object>) element);
        }
        return rows;
    }
}