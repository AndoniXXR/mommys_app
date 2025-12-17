# e926.net API Documentation

**Last Updated:** December 2025  
**API Version:** Based on e621ng (Rails 7.2 Application)  
**Base URL:** `https://e926.net`  
**Main Site (NSFW):** `https://e621.net`

---

## Table of Contents

1. [Overview](#overview)
2. [Relationship to e621.net](#relationship-to-e621net)
3. [Authentication](#authentication)
4. [Rate Limiting](#rate-limiting)
5. [Request Format](#request-format)
6. [Response Format](#response-format)
7. [HTTP Status Codes](#http-status-codes)
8. [Main Endpoints](#main-endpoints)
9. [Database Exports](#database-exports)
10. [OpenAPI Specification](#openapi-specification)
11. [Community Resources](#community-resources)
12. [Terms of Service](#terms-of-service)

---

## Overview

e926.net is the **safe-for-work (SFW) version** of e621.net. The API is **identical** to e621.net's API - both sites share the same database, codebase, and infrastructure. The only difference is that e926 automatically filters content to show only safe-rated posts.

### Key Features
- Identical API to e621.net
- Shares the same database and backend
- Automatically filters to `rating:s` (safe) content only
- Same authentication system
- Same rate limits and rules
- Same endpoints and response formats

### Use Cases
- Family-friendly applications
- Workplace-safe browsing
- Educational projects
- Content filtering demonstrations
- SFW art galleries and portfolios

### Architecture
- **Backend:** Shared Ruby on Rails 7.2 application with e621.net
- **Database:** Shared PostgreSQL database (same posts, tags, users)
- **Filtering:** Server-side rating filter (`rating:s` enforced)
- **Source Code:** https://github.com/e621ng/e621ng

---

## Relationship to e621.net

### Shared Infrastructure

| Component | Shared? | Notes |
|-----------|---------|-------|
| **Database** | ✅ Yes | Identical post/tag/user data |
| **API Endpoints** | ✅ Yes | Same URLs, replace domain |
| **Authentication** | ✅ Yes | Same API keys work on both |
| **Rate Limits** | ✅ Yes | Shared quota between sites |
| **User Accounts** | ✅ Yes | Same login credentials |
| **Source Code** | ✅ Yes | Single codebase with filtering |

### Key Differences

| Aspect | e621.net | e926.net |
|--------|----------|----------|
| **Content Filter** | All ratings (`s`, `q`, `e`) | Only `rating:s` (safe) |
| **Default Search** | No filter | Implicit `rating:s` filter |
| **Explicit Queries** | Allowed | Filtered out server-side |
| **Target Audience** | Adults | General audience |
| **API Responses** | Include all ratings | Only safe-rated posts |

### Important Notes

1. **API Keys:** The same API key works on both e621.net and e926.net
2. **Rate Limiting:** Requests to both sites count toward the same rate limit
3. **User Accounts:** Single sign-on - login on one works for both
4. **Database Exports:** Shared exports include all ratings (not filtered to safe-only)
5. **Post IDs:** Posts have the same ID on both sites

### Content Filtering Behavior

When querying e926.net:

```bash
# This query on e926.net
curl "https://e926.net/posts.json?tags=fox"

# Is equivalent to this on e621.net
curl "https://e621.net/posts.json?tags=fox+rating:s"
```

**Attempting to query explicit content on e926 will return empty results:**

```bash
# This returns no results on e926.net
curl "https://e926.net/posts.json?tags=fox+rating:e"
# Server ignores the rating:e tag and enforces rating:s
```

---

## Authentication

Authentication for e926.net is **identical** to e621.net.

### API Key Generation

1. Log in to your account (works on either e621.net or e926.net)
2. Navigate to **Account > My Profile**
3. Generate an API key in your profile settings
4. Use the same key on both domains

### Authentication Methods

#### 1. **Basic Authentication (Recommended)**

```
Authorization: Basic <base64(username:api_key)>
```

**Example:**
```bash
curl -u "your_username:your_api_key" https://e926.net/posts.json
```

#### 2. **Query String Authentication (Legacy)**

```
https://e926.net/posts.json?login=your_username&api_key=your_api_key
```

### Important Notes

- **Same API key works on both sites** - no need for separate keys
- **Browser impersonation is blocked** - custom User-Agent headers are mandatory
- API keys have the same permissions across both domains

---

## Rate Limiting

Rate limits are **shared** between e621.net and e926.net.

### Hard Limits

| Type | Limit | Enforcement |
|------|-------|-------------|
| **Maximum** | 2 requests/second (combined) | HTTP 503 error if exceeded |
| **Recommended** | 1 request/second sustained | Helps prevent throttling |

### Important: Shared Quota

Requests to **both domains count toward the same limit:**

```python
# These requests share the same rate limit:
requests.get("https://e621.net/posts.json")  # Counts as 1
requests.get("https://e926.net/posts.json")  # Counts as 1
# Total: 2 requests in your quota
```

### Best Practices

1. **Track requests across both domains** if using both
2. **Implement exponential backoff** when receiving 503 errors
3. **Cache responses** when possible
4. **Prefer bulk operations** over many individual requests

---

## Request Format

### User-Agent Requirement

**MANDATORY:** All API requests MUST include a descriptive custom `User-Agent` header:

```
User-Agent: MyProject/1.0 (by username on e621)
```

**Format Guidelines:**
- Include your project name and version
- Include your e621/e926 username
- Example: `SafeFurryViewer/1.5 (by JohnDoe on e926)`

### URL Format

All API endpoints use the `.json` extension:

```
https://e926.net/{endpoint}.json
```

### HTTP Methods

| Method | Usage |
|--------|-------|
| `GET` | Retrieve data |
| `POST` | Create new resources |
| `PATCH`/`PUT` | Update existing resources |
| `DELETE` | Remove resources |

### Query Parameters

Common parameters across endpoints:

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `limit` | integer | varies | Max results per page (0-320) |
| `page` | integer | 1 | Page number (1-750 for most endpoints) |
| `tags` | string | - | Tag search query |
| `search[*]` | various | - | Search filters (endpoint-specific) |

---

## Response Format

### Standard Response Structure

Responses are identical to e621.net, but only include safe-rated content:

```json
{
  "posts": [
    {
      "id": 6047480,
      "created_at": "2025-12-15T16:13:38.307-05:00",
      "rating": "s",
      "tags": {
        "general": ["fox", "solo"],
        "species": ["canine"],
        "artist": ["artist_name"]
      },
      "file": {
        "url": "https://static1.e926.net/data/..."
      },
      "score": {
        "up": 15,
        "down": -2,
        "total": 13
      }
    }
  ]
}
```

**Note:** `rating` field will always be `"s"` (safe) in e926 responses.

### Error Responses

```json
{
  "success": false,
  "message": "Error description",
  "code": "error_code"
}
```

---

## HTTP Status Codes

Status codes are **identical** to e621.net. See the [e621 API documentation](./e621-api-documentation.md#http-status-codes) for the complete list.

### Most Common Codes

| Code | Meaning | Description |
|------|---------|-------------|
| 200 OK | Success | Request completed successfully |
| 403 Forbidden | Access Denied | Insufficient permissions |
| 404 Not Found | Resource Missing | Requested resource doesn't exist |
| 503 Service Unavailable | Rate Limited | Rate limit exceeded |

---

## Main Endpoints

All endpoints from e621.net are available on e926.net with identical syntax. Simply replace the domain.

### Posts

#### Search Posts (Safe-Rated Only)
```http
GET /posts.json
```

**Parameters:**
- `tags` (string): Space-separated tag search
- `limit` (integer): Results per page (max 320)
- `page` (integer): Page number

**Example:**
```bash
curl -H "User-Agent: MyApp/1.0 (by user)" \
  "https://e926.net/posts.json?tags=fox+solo&limit=10"
```

**Implicit Filtering:**
- All results automatically filtered to `rating:s`
- Attempting to query `rating:q` or `rating:e` returns no results

#### Get Single Post
```http
GET /posts/{id}.json
```

**Note:** Returns 404 if the post is not safe-rated, even if the ID exists in the database.

**Example:**
```bash
# This post exists on e621.net but returns 404 on e926.net if not safe
curl -H "User-Agent: MyApp/1.0 (by user)" \
  "https://e926.net/posts/12345.json"
```

#### Update Post
```http
PATCH /posts/{id}.json
```

**Authentication Required:** Yes

**Note:** Can only update safe-rated posts via e926.net API.

### Tags

#### Search Tags
```http
GET /tags.json
```

**Parameters:**
- `search[name_matches]` (string): Tag name pattern
- `search[category]` (integer): Tag category (0-8)
- `search[order]` (string): Sort order
- `limit` (integer): Max 320 results

**Example:**
```bash
curl -H "User-Agent: MyApp/1.0 (by user)" \
  "https://e926.net/tags.json?search[name_matches]=wolf*&search[order]=count"
```

**Note:** Tag searches return all tags, but associated post counts reflect only safe-rated posts.

### Favorites

#### List User's Favorites (Safe Only)
```http
GET /favorites.json?user_id={user_id}
```

**Response:**
```json
{
  "posts": [
    { "id": 123, "rating": "s", ... }
  ]
}
```

**Note:** Only returns favorites that are safe-rated.

#### Add Favorite
```http
POST /favorites.json
```

**Authentication Required:** Yes

**Body:**
```json
{
  "post_id": 12345
}
```

**Note:** Can favorite any post (including explicit) via e926.net, but it won't appear in e926 listings.

### Pools

#### Search Pools
```http
GET /pools.json
```

**Parameters:**
- `search[name_matches]` (string): Pool name pattern
- `search[category]` (string): `series` or `collection`
- `search[order]` (string): Sort order

#### Get Pool (Safe Posts Only)
```http
GET /pools/{id}.json
```

**Response:**
```json
{
  "id": 456,
  "name": "Pool Name",
  "post_ids": [1, 2, 3],
  "post_count": 3
}
```

**Note:** `post_ids` array only includes safe-rated posts from the pool.

### Notes

#### Create Note
```http
POST /notes.json
```

**Authentication Required:** Yes

**Parameters:**
- `note[post_id]` (integer): Post ID (must be safe-rated)
- `note[x]` (integer): X coordinate
- `note[y]` (integer): Y coordinate
- `note[width]` (integer): Note width
- `note[height]` (integer): Note height
- `note[body]` (string): Note content

**Note:** Can only create notes on safe-rated posts via e926.net.

### Users

#### Search Users
```http
GET /users.json
```

**Parameters:**
- `search[name_matches]` (string): Username pattern
- `search[level]` (integer): User level
- `search[order]` (string): Sort order

**Note:** User data is identical on both sites.

### Comments

#### Search Comments (Safe Posts Only)
```http
GET /comments.json
```

**Parameters:**
- `search[post_id]` (string): Comma-separated post IDs
- `search[body_matches]` (string): Comment text search
- `search[creator_name]` (string): Commenter username
- `group_by` (string): `comment` or `post`

**Note:** Only returns comments on safe-rated posts.

### For Complete Endpoint Documentation

See the [e621 API documentation](./e621-api-documentation.md#main-endpoints) for detailed information on all endpoints. All endpoints work identically on e926.net with safe-rating filters applied.

---

## Database Exports

### Export Location

**URL:** https://e621.net/db_export/

**Note:** Database exports are **shared** with e621.net and include **all ratings** (not filtered to safe-only).

### Important Considerations

1. **No Safe-Only Exports:** Exports contain all posts regardless of rating
2. **Manual Filtering Required:** You must filter `rating = 's'` when processing
3. **Same Export Files:** e926.net doesn't have separate export files

### Filtering Example

```sql
-- Import to PostgreSQL
COPY posts FROM '/path/to/posts.csv' CSV HEADER;

-- Query safe-rated posts only
SELECT * FROM posts WHERE rating = 's';
```

```python
import pandas as pd

# Load posts export
df = pd.read_csv('posts.csv.gz', compression='gzip')

# Filter to safe-rated only
safe_posts = df[df['rating'] == 's']
```

---

## OpenAPI Specification

### Official Specification

**URL:** https://e621.wiki/openapi.yaml

### Applicability to e926.net

The OpenAPI specification covers **both** e621.net and e926.net:

- **Server URLs:** Spec lists both `https://e621.net` and `https://e926.net` as valid servers
- **Endpoints:** All endpoints documented work on both domains
- **Filtering:** Spec doesn't explicitly document the safe-rating filter on e926

### Usage

```yaml
# OpenAPI spec servers section
servers:
  - url: 'https://e621.net'
    description: E621 (production)
  - url: 'https://e926.net'
    description: E926 (safe-for-work)
  - url: 'http://localhost:3000'
    description: E621 (Development)
```

### Generating Clients

```bash
# Generate Python client for e926.net
openapi-generator-cli generate \
  -i https://e621.wiki/openapi.yaml \
  -g python \
  -o ./e926-python-client \
  --additional-properties=serverUrl=https://e926.net
```

---

## Community Resources

### Official Resources

| Resource | URL |
|----------|-----|
| **Main Site (SFW)** | https://e926.net |
| **Main Site (NSFW)** | https://e621.net |
| **API Documentation** | https://e621.net/help/api |
| **Database Exports** | https://e621.net/db_export/ |
| **Source Code** | https://github.com/e621ng/e621ng |
| **OpenAPI Spec** | https://e621.wiki/openapi.yaml |

### Community Tools

- **Unofficial Status Page:** https://status.e621.church
- **Community Wiki:** https://e621.wiki
- **Forum:** https://e621.net/forum_topics
- **Discord:** Community-run (check forum for invite)

---

## Terms of Service

**Full Terms:** https://e621.net/static/terms_of_service

### API Usage Highlights

Terms of Service are **shared** between e621.net and e926.net:

1. **Respect Rate Limits:** 1-2 requests/second across both domains
2. **Proper User-Agent:** Always identify your application and username
3. **Content Rules:** Follow site rules when uploading content
4. **Authentication:** Protect API keys like passwords
5. **Scraping Policy:** Use database exports instead of aggressive scraping
6. **Commercial Use:** Review terms for commercial applications
7. **Attribution:** Credit e621.net or e926.net when using data publicly

### Prohibited Actions

- **Bypassing rate limits** (e.g., rotating IPs)
- **Impersonating browsers** (invalid User-Agent)
- **Sharing API keys** between users
- **Excessive automated requests** without using exports
- **Violating DNP (Do Not Post) lists**
- **Uploading copyrighted content** without permission

---

## Example Code

### Python Example (e926-specific)

```python
import requests
import time

class E926Client:
    """Client for e926.net (safe-rated content only)"""
    
    def __init__(self, username, api_key):
        self.base_url = "https://e926.net"
        self.auth = (username, api_key)
        self.headers = {
            "User-Agent": f"MyE926App/1.0 (by {username} on e926)"
        }
        self.rate_limit = 1.0  # seconds between requests
        self.last_request = 0
    
    def _wait_for_rate_limit(self):
        """Ensure we don't exceed rate limits"""
        now = time.time()
        time_since_last = now - self.last_request
        if time_since_last < self.rate_limit:
            time.sleep(self.rate_limit - time_since_last)
        self.last_request = time.time()
    
    def search_posts(self, tags, limit=20, page=1):
        """
        Search for safe-rated posts with tags.
        Note: All results are automatically filtered to rating:s
        """
        self._wait_for_rate_limit()
        
        url = f"{self.base_url}/posts.json"
        params = {
            "tags": tags,
            "limit": limit,
            "page": page
        }
        
        response = requests.get(
            url,
            params=params,
            auth=self.auth,
            headers=self.headers
        )
        
        if response.status_code == 503:
            raise Exception("Rate limit exceeded. Wait before retrying.")
        
        response.raise_for_status()
        return response.json()
    
    def get_post(self, post_id):
        """
        Get a single post by ID.
        Returns None if post is not safe-rated.
        """
        self._wait_for_rate_limit()
        
        url = f"{self.base_url}/posts/{post_id}.json"
        response = requests.get(
            url,
            auth=self.auth,
            headers=self.headers
        )
        
        if response.status_code == 404:
            # Post doesn't exist or isn't safe-rated
            return None
        
        response.raise_for_status()
        return response.json()
    
    def get_safe_posts_from_ids(self, post_ids):
        """
        Get multiple posts, filtering out non-safe ones.
        Returns only posts that are safe-rated.
        """
        safe_posts = []
        
        for post_id in post_ids:
            post_data = self.get_post(post_id)
            if post_data:
                safe_posts.append(post_data)
        
        return safe_posts

# Usage
client = E926Client("your_username", "your_api_key")

# Search for safe fox images
results = client.search_posts("fox solo", limit=10)
print(f"Found {len(results['posts'])} safe-rated posts")

for post in results["posts"]:
    print(f"Post {post['id']}: {post['file']['url']}")
    assert post['rating'] == 's', "All posts should be safe-rated"
```

### JavaScript Example (e926-specific)

```javascript
class E926Client {
  constructor(username, apiKey) {
    this.baseUrl = 'https://e926.net';
    this.auth = btoa(`${username}:${apiKey}`);
    this.headers = {
      'Authorization': `Basic ${this.auth}`,
      'User-Agent': `MyE926App/1.0 (by ${username} on e926)`
    };
    this.rateLimit = 1000; // milliseconds
    this.lastRequest = 0;
  }

  async waitForRateLimit() {
    const now = Date.now();
    const timeSinceLast = now - this.lastRequest;
    if (timeSinceLast < this.rateLimit) {
      await new Promise(resolve => 
        setTimeout(resolve, this.rateLimit - timeSinceLast)
      );
    }
    this.lastRequest = Date.now();
  }

  async searchPosts(tags, limit = 20, page = 1) {
    await this.waitForRateLimit();
    
    const params = new URLSearchParams({
      tags: tags,
      limit: limit.toString(),
      page: page.toString()
    });

    const response = await fetch(
      `${this.baseUrl}/posts.json?${params}`,
      { headers: this.headers }
    );

    if (response.status === 503) {
      throw new Error('Rate limit exceeded');
    }

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}: ${response.statusText}`);
    }

    const data = await response.json();
    
    // Verify all posts are safe-rated
    data.posts.forEach(post => {
      if (post.rating !== 's') {
        console.warn(`Unexpected rating: ${post.rating} for post ${post.id}`);
      }
    });

    return data;
  }

  async getPost(postId) {
    await this.waitForRateLimit();
    
    const response = await fetch(
      `${this.baseUrl}/posts/${postId}.json`,
      { headers: this.headers }
    );

    if (response.status === 404) {
      // Post doesn't exist or isn't safe-rated
      return null;
    }

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}: ${response.statusText}`);
    }

    return await response.json();
  }

  async getSafePostsFromIds(postIds) {
    const safePosts = [];
    
    for (const postId of postIds) {
      const postData = await this.getPost(postId);
      if (postData) {
        safePosts.push(postData);
      }
    }
    
    return safePosts;
  }
}

// Usage
const client = new E926Client('your_username', 'your_api_key');

client.searchPosts('fox solo', 10)
  .then(results => {
    console.log(`Found ${results.posts.length} safe-rated posts`);
    results.posts.forEach(post => {
      console.log(`Post ${post.id}: ${post.file.url}`);
    });
  })
  .catch(error => console.error('Error:', error));
```

### Bash/cURL Examples (e926-specific)

```bash
#!/bin/bash

# Configuration for e926.net (safe-rated only)
USERNAME="your_username"
API_KEY="your_api_key"
USER_AGENT="MyE926Script/1.0 (by $USERNAME on e926)"

# Search safe-rated posts
curl -u "$USERNAME:$API_KEY" \
  -H "User-Agent: $USER_AGENT" \
  "https://e926.net/posts.json?tags=fox+solo&limit=10"

# Get specific post (returns 404 if not safe-rated)
curl -u "$USERNAME:$API_KEY" \
  -H "User-Agent: $USER_AGENT" \
  "https://e926.net/posts/12345.json"

# Search tags (counts reflect safe-rated posts only)
curl -H "User-Agent: $USER_AGENT" \
  "https://e926.net/tags.json?search[name_matches]=wolf*&search[order]=count"

# Compare same post on both sites
echo "=== Checking if post is safe-rated ==="
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
  -H "User-Agent: $USER_AGENT" \
  "https://e926.net/posts/12345.json")

if [ "$HTTP_CODE" == "200" ]; then
  echo "Post 12345 is safe-rated (available on e926)"
else
  echo "Post 12345 is not safe-rated (404 on e926)"
fi
```

---

## Differences Summary

### Content Access

| Feature | e621.net | e926.net |
|---------|----------|----------|
| **Ratings Available** | `s`, `q`, `e` | `s` only |
| **Search Filter** | Optional | Enforced `rating:s` |
| **Post Access** | All posts | Safe posts only |
| **API Behavior** | Returns all ratings | Returns safe only |

### API Behavior Comparison

```python
# Same query on both sites:

# e621.net - returns all ratings
response = requests.get("https://e621.net/posts.json?tags=fox")
# May return posts with rating 's', 'q', or 'e'

# e926.net - returns safe only
response = requests.get("https://e926.net/posts.json?tags=fox")
# Only returns posts with rating 's'

# Attempting to bypass filter:
response = requests.get("https://e926.net/posts.json?tags=fox+rating:e")
# Returns empty results - server enforces rating:s
```

### Use Case Recommendations

**Use e926.net API when:**
- Building family-friendly applications
- Workplace-safe content browsing
- Educational projects
- Public displays or demos
- Content that needs to be SFW-guaranteed

**Use e621.net API when:**
- Need access to all content
- Building comprehensive tools
- Research requiring full dataset
- Adult-oriented applications

---

## FAQ (e926-specific)

### General Questions

**Q: What is e926.net?**  
A: e926.net is the safe-for-work version of e621.net. It shows only safe-rated content but shares the same database and API.

**Q: Do I need a separate account for e926.net?**  
A: No. Your e621.net account works on e926.net and vice versa.

**Q: Will my API key work on both sites?**  
A: Yes. API keys are shared between e621.net and e926.net.

### Content Filtering

**Q: Can I access explicit content via the e926.net API?**  
A: No. The server enforces safe-rating filters and will return empty results for explicit queries.

**Q: If I favorite an explicit post, will it show on e926.net?**  
A: The favorite action works, but the post won't appear in your e926 favorites listings.

**Q: Can I upload content via e926.net?**  
A: Yes, but uploads are not automatically filtered - you can upload any rating. The filtering only applies to viewing/searching.

### API Behavior

**Q: Do rate limits apply separately to each domain?**  
A: No. Rate limits are **shared** between e621.net and e926.net.

**Q: Will a post ID from e621.net work on e926.net?**  
A: Only if the post is safe-rated. Non-safe posts return 404 on e926.net.

**Q: Can I see post counts for explicit tags on e926.net?**  
A: Tag searches return all tags, but post counts reflect only safe-rated posts.

### Development

**Q: Should I use e926.net or e621.net for my app?**  
A: Use e926.net if your app is SFW-only. Use e621.net if you need all content or offer filtering options to users.

**Q: Can I switch between domains dynamically?**  
A: Yes. Just change the base URL in your API client. Same endpoints work on both.

**Q: Are database exports filtered for e926.net?**  
A: No. Database exports are shared with e621.net and include all ratings.

---

## Support & Contact

### Official Support

- **Help Pages:** https://e621.net/help (applies to e926.net too)
- **Forum:** https://e621.net/forum_topics
- **Discord:** Community-run (check forum)

### Reporting Issues

- **API Bugs:** Report on GitHub: https://github.com/e621ng/e621ng/issues
- **Content Issues:** Use site's internal reporting system
- **Security Issues:** See SECURITY.md in GitHub repository

### Contributing

The e621ng codebase is open source and powers both sites:
- **Repository:** https://github.com/e621ng/e621ng
- **License:** MIT
- **Contributors:** 63 active contributors

---

## License

This documentation is provided for informational purposes. The e926.net API and service are subject to the same [Terms of Service](https://e621.net/static/terms_of_service) as e621.net.

The e621ng software is licensed under the MIT License. See: https://github.com/e621ng/e621ng/blob/master/LICENSE

---

**Document Version:** 1.0  
**Last Updated:** December 15, 2025  
**Maintained By:** e621 Community  
**Sources:**
1. https://e926.net/help/api
2. https://e621.wiki/openapi.yaml
3. https://github.com/e621ng/e621ng
4. https://github.com/e621ng/e621ng/wiki
5. Live API endpoint testing on both domains

For the most up-to-date information, always refer to the official e621.net help pages and GitHub repository.