# e621.net API Documentation

**Last Updated:** December 2025  
**API Version:** Based on e621ng (Rails 7.2 Application)  
**Base URL:** `https://e621.net`  
**Alternative Safe-For-Work URL:** `https://e926.net`

---

## Table of Contents

1. [Overview](#overview)
2. [Authentication](#authentication)
3. [Rate Limiting](#rate-limiting)
4. [Request Format](#request-format)
5. [Response Format](#response-format)
6. [HTTP Status Codes](#http-status-codes)
7. [Main Endpoints](#main-endpoints)
8. [Database Exports](#database-exports)
9. [OpenAPI Specification](#openapi-specification)
10. [Community Resources](#community-resources)
11. [Terms of Service](#terms-of-service)

---

## Overview

e621.net provides a comprehensive RESTful JSON API for accessing and manipulating content. The API is built on Ruby on Rails and is a fork of the Danbooru project. The codebase is open source and available at: https://github.com/e621ng/e621ng

### Key Features
- Full CRUD operations for posts, tags, pools, and more
- Advanced search capabilities with tag-based queries
- Reverse image search (IQDB)
- User authentication with API keys
- Bulk data exports
- Community-maintained OpenAPI specification

### Architecture
- **Backend:** Ruby on Rails 7.2
- **Database:** PostgreSQL
- **Search Engine:** OpenSearch
- **Source Code:** https://github.com/e621ng/e621ng
- **License:** MIT (see repository for details)

---

## Authentication

### API Key Generation

1. Log in to your e621 account
2. Navigate to **Account > My Profile**
3. Generate an API key in your profile settings

### Authentication Methods

#### 1. **Basic Authentication (Recommended)**

Include an `Authorization` header with Base64-encoded credentials:

```
Authorization: Basic <base64(username:api_key)>
```

**Example:**
```bash
curl -u "your_username:your_api_key" https://e621.net/posts.json
```

#### 2. **Query String Authentication (Legacy)**

Pass credentials as URL parameters (not recommended for security):

```
https://e621.net/posts.json?login=your_username&api_key=your_api_key
```

### Important Notes

- **Browser impersonation is blocked** - custom User-Agent headers are mandatory
- API keys have the same permissions as your user account
- Treat your API key like a password - never share it publicly

---

## Rate Limiting

### Hard Limits

| Type | Limit | Enforcement |
|------|-------|-------------|
| **Maximum** | 2 requests/second | HTTP 503 error if exceeded |
| **Recommended** | 1 request/second sustained | Helps prevent throttling |

### Best Practices

1. **Implement exponential backoff** when receiving 503 errors
2. **Cache responses** when possible
3. **Use bulk endpoints** instead of making many individual requests
4. **Monitor your request rate** to stay within limits

### Bulk Data Access

For large-scale data needs, use the [daily database exports](#database-exports) instead of hammering the API.

---

## Request Format

### User-Agent Requirement

**MANDATORY:** All API requests MUST include a descriptive custom `User-Agent` header:

```
User-Agent: MyProject/1.0 (by username on e621)
```

**Format Guidelines:**
- Include your project name and version
- Include your e621 username
- Example: `FurryWallpaperDownloader/2.3 (by JohnDoe on e621)`

### URL Format

All API endpoints use the `.json` extension:

```
https://e621.net/{endpoint}.json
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
| `limit` | integer | varies | Max results per page (0-320, some endpoints 0-500) |
| `page` | integer | 1 | Page number (1-750 for most endpoints) |
| `search[*]` | various | - | Search filters (endpoint-specific) |

---

## Response Format

### Standard Response Structure

All responses are JSON objects or arrays:

```json
{
  "posts": [
    {
      "id": 6047480,
      "created_at": "2025-12-15T16:13:38.307-05:00",
      "updated_at": "2025-12-15T16:14:11.534-05:00",
      "file": {
        "width": 2146,
        "height": 1717,
        "ext": "png",
        "size": 3202517,
        "md5": "e6a1c52f9b0741c8ea3a6f35ea0f743b",
        "url": "https://static1.e621.net/data/..."
      },
      "preview": {
        "width": 320,
        "height": 256,
        "url": "https://static1.e621.net/data/preview/..."
      },
      "sample": { ... },
      "score": { ... },
      "tags": { ... },
      "rating": "s",
      "fav_count": 0,
      "sources": [],
      "pools": [],
      "relationships": { ... }
    }
  ]
}
```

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

### Success Codes

| Code | Meaning | Description |
|------|---------|-------------|
| 200 OK | Success | Request completed successfully |
| 201 Created | Resource Created | New resource created successfully |
| 204 No Content | Success | Operation succeeded, no content to return |
| 302 Found | Redirect | Temporary redirect (often for successful mutations) |

### Client Error Codes

| Code | Meaning | Description |
|------|---------|-------------|
| 400 Bad Request | Invalid Input | Malformed request or invalid parameters |
| 403 Forbidden | Access Denied | Insufficient permissions or auth failure |
| 404 Not Found | Resource Missing | Requested resource doesn't exist |
| 406 Not Acceptable | Request Error | Request cannot be processed as-is |
| 412 Precondition Failed | Validation Error | Pre-condition not met (e.g., missing file) |
| 420 Invalid Record | Validation Failed | Record validation failed |
| 421 User Throttled | Rate Limited (User) | User-specific rate limit exceeded |
| 422 Unprocessable Entity | Validation Failed | Request valid but contains semantic errors |
| 423 Locked | Resource Locked | Resource is locked and cannot be modified |
| 424 Failed Dependency | Dependency Error | Related operation failed |

### Server Error Codes

| Code | Meaning | Description |
|------|---------|-------------|
| 500 Internal Server Error | Server Error | Unexpected server-side error |
| 502 Bad Gateway | Gateway Error | Invalid response from upstream server |
| 503 Service Unavailable | Rate Limited | Server overloaded or **rate limit exceeded** |
| 520 Unknown Error | CloudFlare Error | CloudFlare-specific error |
| 522 Connection Timed Out | Timeout | Origin server timeout |
| 524 Timeout | Gateway Timeout | CloudFlare timeout waiting for response |
| 525 SSL Handshake Failed | SSL Error | SSL/TLS negotiation failed |

### Rate Limiting Details

**HTTP 503** is the primary indicator you've hit the rate limit. Implement exponential backoff:

```python
if response.status_code == 503:
    wait_time *= 2  # Double wait time
    time.sleep(wait_time)
    retry_request()
```

---

## Main Endpoints

### Posts

#### Search Posts
```http
GET /posts.json
```

**Parameters:**
- `tags` (string): Space-separated tag search (e.g., `fox solo rating:s`)
- `limit` (integer): Results per page (max 320)
- `page` (integer): Page number
- `md5` (string): Search by MD5 hash
- `random` (boolean): Return random posts

**Example:**
```bash
curl -H "User-Agent: MyApp/1.0 (by user)" \
  "https://e621.net/posts.json?tags=fox+solo&limit=10"
```

#### Get Single Post
```http
GET /posts/{id}.json
```

**Response:**
```json
{
  "post": {
    "id": 12345,
    "created_at": "2024-01-01T00:00:00.000-05:00",
    "file": { ... },
    "preview": { ... },
    "sample": { ... },
    "tags": {
      "general": ["fox", "solo"],
      "species": ["canine"],
      "character": [],
      "copyright": [],
      "artist": ["artist_name"],
      "invalid": [],
      "lore": [],
      "meta": []
    },
    "rating": "s",
    "score": {
      "up": 15,
      "down": -2,
      "total": 13
    },
    "fav_count": 8,
    "comment_count": 3,
    "description": "Post description",
    "sources": ["https://example.com/source"],
    "pools": [456],
    "relationships": {
      "parent_id": null,
      "has_children": false,
      "has_active_children": false,
      "children": []
    }
  }
}
```

#### Update Post
```http
PATCH /posts/{id}.json
```

**Authentication Required:** Yes

**Body Parameters:**
- `post[tag_string]` (string): Replace all tags
- `post[tag_string_diff]` (string): Add/remove tags (prefix `-` to remove)
- `post[source]` (string): Replace sources
- `post[source_diff]` (string): Add/remove sources
- `post[description]` (string): Post description
- `post[rating]` (string): `s` (safe), `q` (questionable), `e` (explicit)
- `post[parent_id]` (integer): Parent post ID
- `post[edit_reason]` (string): Reason for edit
- `post[is_rating_locked]` (boolean): Lock rating (Privileged+)
- `post[is_note_locked]` (boolean): Lock notes (Janitor+)
- `post[bg_color]` (string): Background color (Janitor+)

#### Upload Post
```http
POST /uploads.json
```

**Authentication Required:** Yes

**Form-Data Parameters:**
- `upload[file]` (binary): Image/video file (mutually exclusive with URL)
- `upload[source_url]` (string): Source URL (mutually exclusive with file)
- `upload[tag_string]` (string): Space-separated tags (minimum 4 tags)
- `upload[rating]` (string): `s`, `q`, or `e`
- `upload[source]` (string): Source URL
- `upload[description]` (string): Post description
- `upload[parent_id]` (integer): Parent post ID
- `upload[locked_tags]` (string): Admin-only locked tags

**Response:**
```json
{
  "success": true,
  "location": "/posts/12345",
  "post_id": 12345
}
```

#### Delete Post
```http
POST /moderator/post/posts/{id}/delete.json
```

**Authentication Required:** Yes (Approve Posts permission)

**Parameters:**
- `reason` (string): Deletion reason (required if no active flag)
- `move_favorites` (boolean): Move favorites to parent
- `copy_sources` (boolean): Copy sources to parent
- `copy_tags` (boolean): Copy tags to parent
- `commit` (string): Must be "Delete"

#### Vote on Post
```http
POST /posts/{id}/votes.json
```

**Authentication Required:** Yes

**Parameters:**
- `score` (integer): `1` (upvote) or `-1` (downvote)
- `no_unvote` (boolean): Prevent toggling vote off

**Response:**
```json
{
  "score": 14,
  "up": 16,
  "down": -2,
  "our_score": 1
}
```

### Tags

#### Search Tags
```http
GET /tags.json
```

**Parameters:**
- `search[name_matches]` (string): Tag name pattern (supports `*` wildcard)
- `search[category]` (integer): Tag category (0-8, see below)
- `search[order]` (string): `count`, `date`, `name`, `similarity`
- `search[hide_empty]` (boolean): Hide tags with 0 posts
- `search[has_wiki]` (boolean): Filter by wiki presence
- `limit` (integer): Max 320 results

**Tag Categories:**
- `0` - General
- `1` - Artist
- `3` - Copyright
- `4` - Character
- `5` - Species
- `6` - Invalid
- `7` - Meta
- `8` - Lore

**Example:**
```bash
curl -H "User-Agent: MyApp/1.0 (by user)" \
  "https://e621.net/tags.json?search[name_matches]=wolf*&search[order]=count"
```

#### Get Tag
```http
GET /tags/{id_or_name}.json
```

#### Update Tag
```http
PATCH /tags/{id}.json
```

**Authentication Required:** Yes (Admin+ if locked or post_count > 100)

**Parameters:**
- `tag[category]` (integer): Tag category
- `tag[is_locked]` (boolean): Lock tag (Admin+)

### Favorites

#### List User's Favorites
```http
GET /favorites.json?user_id={user_id}
```

**Authentication Required:** If user has hidden favorites and you're not them/Mod+

**Response:**
```json
{
  "posts": [
    { ... }
  ]
}
```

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

**Response:**
```json
{
  "post_id": 12345,
  "favorite_count": 9
}
```

#### Remove Favorite
```http
DELETE /favorites/{post_id}.json
```

**Authentication Required:** Yes

### Pools

#### Search Pools
```http
GET /pools.json
```

**Parameters:**
- `search[name_matches]` (string): Pool name pattern
- `search[description_matches]` (string): Description search
- `search[creator_name]` (string): Creator username
- `search[category]` (string): `series` or `collection`
- `search[is_active]` (boolean): Active pools only
- `search[order]` (string): `name`, `created_at`, `post_count`, `id`

#### Get Pool
```http
GET /pools/{id}.json
```

**Response:**
```json
{
  "id": 456,
  "name": "Pool Name",
  "created_at": "2024-01-01T00:00:00.000-05:00",
  "updated_at": "2024-06-01T00:00:00.000-05:00",
  "creator_id": 789,
  "description": "Pool description",
  "is_active": true,
  "category": "series",
  "post_ids": [1, 2, 3, 4, 5],
  "creator_name": "username",
  "post_count": 5
}
```

#### Create Pool
```http
POST /pools.json
```

**Authentication Required:** Yes

**Parameters:**
- `pool[name]` (string): Pool name (required)
- `pool[description]` (string): Pool description
- `pool[category]` (string): `series` or `collection`
- `pool[is_active]` (boolean): Active status
- `pool[post_ids_string]` (string): Space-separated post IDs
- `pool[post_ids]` (array): Array of post IDs

#### Update Pool
```http
PATCH /pools/{id}.json
```

**Authentication Required:** Yes

#### Add Post to Pool
```http
POST /pool_element.json
```

**Parameters:**
- `pool_id` (integer): Pool ID (mutually exclusive with pool_name)
- `pool_name` (string): Pool name (mutually exclusive with pool_id)
- `post_id` (integer): Post ID to add

### Notes

#### Search Notes
```http
GET /notes.json
```

**Parameters:**
- `search[post_id]` (integer): Filter by post
- `search[post_tags_match]` (string): Filter by post tags
- `search[body_matches]` (string): Note content search
- `search[creator_name]` (string): Creator username
- `search[is_active]` (boolean): Active notes only

#### Create Note
```http
POST /notes.json
```

**Authentication Required:** Yes

**Parameters:**
- `note[post_id]` (integer): Post ID
- `note[x]` (integer): X coordinate
- `note[y]` (integer): Y coordinate
- `note[width]` (integer): Note width
- `note[height]` (integer): Note height
- `note[body]` (string): Note content

#### Update Note
```http
PATCH /notes/{id}.json
```

**Parameters:**
- `note[x]` (integer): X coordinate
- `note[y]` (integer): Y coordinate
- `note[width]` (integer): Note width
- `note[height]` (integer): Note height
- `note[body]` (string): Note content

#### Delete Note
```http
DELETE /notes/{id}.json
```

**Authentication Required:** Yes (Owner or Moderator+)

### Users

#### Search Users
```http
GET /users.json
```

**Parameters:**
- `search[name_matches]` (string): Username pattern
- `search[level]` (integer): Exact user level
- `search[min_level]` (integer): Minimum level
- `search[max_level]` (integer): Maximum level
- `search[can_upload_free]` (boolean): Unrestricted uploaders
- `search[can_approve_posts]` (boolean): Users who can approve posts
- `search[order]` (string): `name`, `post_upload_count`, `note_count`

#### Get User
```http
GET /users/{id_or_username}.json
```

**Response:**
```json
{
  "id": 789,
  "name": "username",
  "level": 30,
  "created_at": "2020-01-01T00:00:00.000-05:00",
  "post_upload_count": 150,
  "post_update_count": 500,
  "note_update_count": 75,
  "is_banned": false,
  "can_approve_posts": true,
  "can_upload_free": true,
  "level_string": "Contributor",
  "avatar_id": 12345
}
```

### Artists

#### Search Artists
```http
GET /artists.json
```

**Parameters:**
- `search[name]` (string): Artist name
- `search[url_matches]` (string): URL pattern match
- `search[is_active]` (boolean): Active artists only
- `search[order]` (string): `name`, `updated_at`, `post_count`

#### Get Artist
```http
GET /artists/{id_or_name}.json
```

#### Create Artist
```http
POST /artists.json
```

**Authentication Required:** Yes

**Parameters:**
- `artist[name]` (string): Artist name
- `artist[other_names]` (array): Alternative names (max 25, truncated to 100 chars each)
- `artist[urls]` (array): Associated URLs (max 25)
- `artist[group_name]` (string): Group/circle name
- `artist[linked_user_id]` (integer): Linked e621 user ID
- `artist[notes]` (string): Notes (max 250,000 chars)

### Comments

#### Search Comments
```http
GET /comments.json
```

**Parameters:**
- `search[post_id]` (string): Comma-separated post IDs
- `search[post_tags_match]` (string): Filter by post tags
- `search[body_matches]` (string): Comment text search
- `search[creator_name]` (string): Commenter username
- `search[is_hidden]` (boolean): Hidden comments (Mod+ only)
- `group_by` (string): `comment` or `post` (required for search)

#### Create Comment
```http
POST /comments.json
```

**Authentication Required:** Yes

**Parameters:**
- `comment[post_id]` (integer): Post ID
- `comment[body]` (string): Comment text (required)
- `comment[is_sticky]` (boolean): Sticky comment (Janitor+)
- `comment[is_hidden]` (boolean): Hidden comment (Mod+)

### Post Flags

#### Search Post Flags
```http
GET /post_flags.json
```

**Parameters:**
- `search[post_id]` (integer): Post ID
- `search[creator_name]` (string): Flagger username
- `search[type]` (string): Flag type
- `search[is_resolved]` (boolean): Resolved flags
- `search[reason_matches]` (string): Reason text search

#### Create Post Flag
```http
POST /post_flags.json
```

**Authentication Required:** Yes

**Parameters:**
- `post_flag[post_id]` (integer): Post ID (required)
- `post_flag[reason_name]` (string): Flag reason (required)
  - `uploading_guidelines`
  - `young_human`
  - `dnp_artist`
  - `pay_content`
  - `trace`
  - `previously_deleted`
  - `real_porn`
  - `corrupt`
  - `inferior`
- `post_flag[parent_id]` (integer): Parent post ID
- `post_flag[note]` (string): Additional notes

### IQDB (Reverse Image Search)

#### Query IQDB (GET)
```http
GET /iqdb_queries.json
```

**Parameters:**
- `search[url]` (string): Image URL
- `search[post_id]` (integer): Post ID
- `search[hash]` (string): Image hash
- `search[score_cutoff]` (number): Minimum similarity score

#### Query IQDB (POST)
```http
POST /iqdb_queries.json
```

**Form-Data or JSON:**
- `search[file]` (binary): Image file upload
- `search[url]` (string): Image URL
- `search[post_id]` (integer): Post ID
- `search[hash]` (string): Image hash
- `search[score_cutoff]` (number): Minimum similarity score

**Response:**
```json
{
  "posts": [
    {
      "hash": "abc123",
      "post_id": 12345,
      "score": 95.5,
      "post": {
        "posts": { ... }
      }
    }
  ]
}
```

### DMails (Direct Messages)

#### Search DMails
```http
GET /dmails.json
```

**Authentication Required:** Yes

**Parameters:**
- `search[to_name]` (string): Recipient username
- `search[from_name]` (string): Sender username
- `search[title_matches]` (string): Subject search
- `search[message_matches]` (string): Message body search
- `search[is_read]` (boolean): Read status
- `search[is_deleted]` (boolean): Deletion status

#### Get DMail
```http
GET /dmails/{id}.json
```

**Note:** Fetching a DMail does NOT mark it as read.

### Blips (Short Posts)

#### Search Blips
```http
GET /blips.json
```

**Parameters:**
- `search[creator_name]` (string): Creator username
- `search[body_matches]` (string): Blip content search
- `search[response_to]` (integer): Parent blip ID

#### Create Blip
```http
POST /blips.json
```

**Authentication Required:** Yes

**Parameters:**
- `blip[body]` (string): Blip content (required)
- `blip[response_to]` (integer): Parent blip ID (for replies)

### Forum

#### Search Forum Topics
```http
GET /forum_topics.json
```

**Parameters:**
- `search[title_matches]` (string): Topic title search
- `search[category_id]` (integer): Forum category
- `search[creator_name]` (string): Creator username

#### Search Forum Posts
```http
GET /forum_posts.json
```

**Parameters:**
- `search[topic_id]` (integer): Topic ID
- `search[creator_name]` (string): Creator username
- `search[body_matches]` (string): Post content search

### Takedowns

#### Search Takedowns
```http
GET /takedowns.json
```

**Parameters:**
- `search[status]` (string): `approved`, `denied`, `partial`, `pending`
- `search[source]` (string): Takedown source (Mod+)
- `search[reason]` (string): Takedown reason (Mod+)
- `search[creator_name]` (string): Creator (Mod+)

#### Create Takedown
```http
POST /takedowns.json
```

**Authentication Required:** Yes

**Parameters:**
- `takedown[email]` (string): Contact email (required)
- `takedown[reason]` (string): Takedown reason (required)
- `takedown[source]` (string): Content source
- `takedown[instructions]` (string): Additional instructions
- `takedown[post_ids]` (array): Post IDs to take down
- `takedown[reason_hidden]` (boolean): Hide reason publicly

### Post Versions

#### Search Post Versions
```http
GET /post_versions.json
```

**Parameters:**
- `search[post_id]` (integer): Post ID
- `search[updater_name]` (string): Editor username
- `search[rating_changed]` (boolean): Rating was changed
- `search[source_changed]` (boolean): Source was changed
- `search[description_changed]` (boolean): Description was changed
- `search[uploads]` (string): `included`, `excluded`, `only`
- `page` (integer): Limited to first 10,000 results via pagination

**Response:** Array of post version objects showing historical changes

### Tag Aliases

#### Search Tag Aliases
```http
GET /tag_aliases.json
```

**Parameters:**
- `search[name_matches]` (string): Tag name pattern
- `search[antecedent_name]` (string): Original tag name
- `search[consequent_name]` (string): Aliased-to tag name
- `search[status]` (string): `approved`, `active`, `deleted`, `pending`, `processing`, `queued`, `retired`, `error`
- `search[creator_name]` (string): Creator username

#### Get Tag Alias
```http
GET /tag_aliases/{id}.json
```

#### Create Tag Alias Request
```http
POST /tag_alias_requests.json
```

**Authentication Required:** Yes

**Parameters:**
- `tag_alias[antecedent_name]` (string): Original tag (required)
- `tag_alias[consequent_name]` (string): New tag name (required)
- `tag_alias[reason]` (string): Alias reason (required)
- `tag_alias[skip_forum]` (boolean): Skip forum topic (Admin+)

### Tag Implications

#### Search Tag Implications
```http
GET /tag_implications.json
```

**Parameters:**
- `search[name_matches]` (string): Tag name pattern
- `search[antecedent_name]` (string): Implying tag
- `search[consequent_name]` (string): Implied tag
- `search[status]` (string): Status (same values as aliases)

#### Create Tag Implication Request
```http
POST /tag_implication_requests.json
```

**Authentication Required:** Yes

**Parameters:**
- `tag_implication[antecedent_name]` (string): Implying tag (required)
- `tag_implication[consequent_name]` (string): Implied tag (required)
- `tag_implication[reason]` (string): Implication reason (required)
- `tag_implication[skip_forum]` (boolean): Skip forum topic (Admin+)

### Bulk Update Requests

#### Search Bulk Update Requests
```http
GET /bulk_update_requests.json
```

**Parameters:**
- `search[user_name]` (string): Requester username
- `search[approver_name]` (string): Approver username
- `search[status]` (string): `approved`, `rejected`, `pending` (comma-separated)
- `search[title_matches]` (string): Title search
- `search[script_matches]` (string): Script content search

### Mod Actions

#### Search Mod Actions
```http
GET /mod_actions.json
```

**Parameters:**
- `search[creator_name]` (string): Moderator username
- `search[action]` (string): Action type (see ModActionActions enum in OpenAPI spec)

#### Get Mod Action
```http
GET /mod_actions/{id}.json
```

---

## Database Exports

For researchers, archivists, and developers needing bulk data access, e621 provides daily PostgreSQL database dumps.

### Export Location

**URL:** https://e621.net/db_export/

### Available Files

Typical exports include:
- `posts.csv.gz` - All post metadata
- `tags.csv.gz` - Tag information
- `tag_aliases.csv.gz` - Tag alias relationships
- `tag_implications.csv.gz` - Tag implication relationships
- `pools.csv.gz` - Pool metadata
- `pool_posts.csv.gz` - Pool-post relationships
- `users.csv.gz` - Public user data

### Usage Notes

1. **Compressed Format:** Files are gzip-compressed CSV
2. **Update Frequency:** Daily (typically overnight US time)
3. **Size:** Full exports can be several gigabytes
4. **Alternative to API:** Use exports instead of crawling the API
5. **Import Process:** Direct import into PostgreSQL or parse CSV programmatically

### Example Usage

```bash
# Download posts export
wget https://e621.net/db_export/posts.csv.gz

# Decompress
gunzip posts.csv.gz

# Import to PostgreSQL
psql -U youruser -d yourdatabase -c "COPY posts FROM '/path/to/posts.csv' CSV HEADER;"
```

---

## OpenAPI Specification

### Official Specification

**URL:** https://e621.wiki/openapi.yaml

### Community Maintained

The OpenAPI 3.0 specification is community-maintained by **Donovan_DMC** and hosted on GitHub:
- **Repository:** https://github.com/DonovanDMC/E621OpenAPI
- **Forum Discussion:** https://e621.net/forum_topics/46279
- **License:** MIT

### Usage

The spec provides:
- Complete endpoint documentation
- Request/response schemas
- Authentication details
- Parameter specifications
- Example requests

### Integration

Import the spec into tools like:
- **Swagger UI** - Interactive API documentation
- **Postman** - API testing and development
- **API Client Generators** - Auto-generate clients in your language

```bash
# Example: Generate Python client
openapi-generator-cli generate \
  -i https://e621.wiki/openapi.yaml \
  -g python \
  -o ./e621-python-client
```

---

## Community Resources

### Official Resources

| Resource | URL |
|----------|-----|
| **Main Site** | https://e621.net |
| **Safe Mode** | https://e926.net |
| **API Documentation** | https://e621.net/help/api |
| **Database Exports** | https://e621.net/db_export/ |
| **Source Code** | https://github.com/e621ng/e621ng |
| **OpenAPI Spec** | https://e621.wiki/openapi.yaml |

### Development Resources

| Resource | Description |
|----------|-------------|
| **e621ng Repository** | Rails 7.2 codebase, MIT licensed |
| **Contributors** | 63 contributors, 458 GitHub stars |
| **Docker Setup** | Development environment via Docker Compose |
| **Tech Stack** | Ruby 60.6%, HTML 16.1%, JavaScript 10.1%, SCSS 6.9% |

### Community Tools

- **Unofficial Status Page:** https://status.e621.church
- **Community Wiki:** https://e621.wiki
- **Forum:** https://e621.net/forum_topics
- **Discord:** Community-run (check forum for invite)

---

## Terms of Service

**Full Terms:** https://e621.net/static/terms_of_service

### API Usage Highlights

1. **Respect Rate Limits:** Stay within 1-2 requests/second
2. **Proper User-Agent:** Always identify your application and username
3. **Content Rules:** Follow site rules when uploading content
4. **Authentication:** Protect API keys like passwords
5. **Scraping Policy:** Use database exports instead of aggressive scraping
6. **Commercial Use:** Review terms for commercial applications
7. **Attribution:** Credit e621.net when using data publicly

### Prohibited Actions

- **Bypassing rate limits** (e.g., rotating IPs)
- **Impersonating browsers** (invalid User-Agent)
- **Sharing API keys** between users
- **Excessive automated requests** without using exports
- **Violating DNP (Do Not Post) lists**
- **Uploading copyrighted content** without permission

### Account Suspension

Violations may result in:
- API access revocation
- Account suspension/ban
- IP blocking

---

## Example Code

### Python Example

```python
import requests
import time

class E621Client:
    def __init__(self, username, api_key):
        self.base_url = "https://e621.net"
        self.auth = (username, api_key)
        self.headers = {
            "User-Agent": f"MyE621App/1.0 (by {username} on e621)"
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
        """Search for posts with tags"""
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
        response.raise_for_status()
        return response.json()
    
    def get_post(self, post_id):
        """Get a single post by ID"""
        self._wait_for_rate_limit()
        
        url = f"{self.base_url}/posts/{post_id}.json"
        response = requests.get(
            url,
            auth=self.auth,
            headers=self.headers
        )
        response.raise_for_status()
        return response.json()
    
    def add_favorite(self, post_id):
        """Add a post to favorites"""
        self._wait_for_rate_limit()
        
        url = f"{self.base_url}/favorites.json"
        data = {"post_id": post_id}
        response = requests.post(
            url,
            json=data,
            auth=self.auth,
            headers=self.headers
        )
        response.raise_for_status()
        return response.json()

# Usage
client = E621Client("your_username", "your_api_key")
results = client.search_posts("fox solo rating:s", limit=10)
for post in results["posts"]:
    print(f"Post {post['id']}: {post['file']['url']}")
```

### JavaScript Example

```javascript
class E621Client {
  constructor(username, apiKey) {
    this.baseUrl = 'https://e621.net';
    this.auth = btoa(`${username}:${apiKey}`);
    this.headers = {
      'Authorization': `Basic ${this.auth}`,
      'User-Agent': `MyE621App/1.0 (by ${username} on e621)`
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

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}: ${response.statusText}`);
    }

    return await response.json();
  }

  async getPost(postId) {
    await this.waitForRateLimit();
    
    const response = await fetch(
      `${this.baseUrl}/posts/${postId}.json`,
      { headers: this.headers }
    );

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}: ${response.statusText}`);
    }

    return await response.json();
  }

  async addFavorite(postId) {
    await this.waitForRateLimit();
    
    const response = await fetch(
      `${this.baseUrl}/favorites.json`,
      {
        method: 'POST',
        headers: {
          ...this.headers,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({ post_id: postId })
      }
    );

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}: ${response.statusText}`);
    }

    return await response.json();
  }
}

// Usage
const client = new E621Client('your_username', 'your_api_key');
client.searchPosts('fox solo rating:s', 10)
  .then(results => {
    results.posts.forEach(post => {
      console.log(`Post ${post.id}: ${post.file.url}`);
    });
  })
  .catch(error => console.error('Error:', error));
```

### Bash/cURL Examples

```bash
#!/bin/bash

# Configuration
USERNAME="your_username"
API_KEY="your_api_key"
USER_AGENT="MyE621Script/1.0 (by $USERNAME on e621)"

# Search posts
curl -u "$USERNAME:$API_KEY" \
  -H "User-Agent: $USER_AGENT" \
  "https://e621.net/posts.json?tags=fox+solo&limit=10"

# Get specific post
curl -u "$USERNAME:$API_KEY" \
  -H "User-Agent: $USER_AGENT" \
  "https://e621.net/posts/12345.json"

# Add favorite
curl -u "$USERNAME:$API_KEY" \
  -H "User-Agent: $USER_AGENT" \
  -H "Content-Type: application/json" \
  -X POST \
  -d '{"post_id": 12345}' \
  "https://e621.net/favorites.json"

# Search tags
curl -H "User-Agent: $USER_AGENT" \
  "https://e621.net/tags.json?search[name_matches]=wolf*&search[order]=count"

# Download database export
wget -U "$USER_AGENT" https://e621.net/db_export/posts.csv.gz
```

---

## Advanced Topics

### CORS (Cross-Origin Resource Sharing)

e621 API supports CORS for `GET` and `POST` requests:

- **Allowed Methods:** `GET`, `POST`
- **Not Allowed:** `PATCH`, `PUT`, `DELETE`

This means you can make read-only requests from browsers without proxy servers.

### Pagination Best Practices

Most endpoints support pagination with `limit` and `page`:

```python
def get_all_results(client, tags):
    """Fetch all results for a tag search"""
    all_posts = []
    page = 1
    
    while True:
        results = client.search_posts(tags, limit=320, page=page)
        posts = results.get("posts", [])
        
        if not posts:
            break
            
        all_posts.extend(posts)
        page += 1
        
        # Most endpoints max out at page 750
        if page > 750:
            break
    
    return all_posts
```

**Important Notes:**
- Maximum `limit` is usually 320 (500 for some endpoints)
- Maximum `page` is usually 750
- Post versions limited to first 10,000 results

### Search Operators

Tag searches support advanced operators:

| Operator | Example | Description |
|----------|---------|-------------|
| Space | `fox solo` | AND (must have both tags) |
| `~` | `~fox ~wolf` | OR (either tag) |
| `-` | `-human` | NOT (exclude tag) |
| `*` | `wolf*` | Wildcard match |
| `order:` | `order:score` | Sort results |
| `rating:` | `rating:s` | Filter by rating |
| `score:` | `score:>10` | Score threshold |
| `favcount:` | `favcount:>=5` | Favorite count |
| `user:` | `user:username` | Uploaded by user |
| `pool:` | `pool:123` | Posts in pool |
| `parent:` | `parent:12345` | Child of post |
| `child:` | `child:any` | Has children |

**Example Complex Search:**
```
fox solo rating:s score:>50 -human order:favcount
```
Translation: "Safe-rated solo fox images with score above 50, excluding humans, sorted by favorite count"

### Error Handling

Robust API clients should handle all error scenarios:

```python
import time
import requests

def make_request_with_retry(url, max_retries=3):
    """Make API request with exponential backoff on rate limit"""
    retries = 0
    wait_time = 1
    
    while retries < max_retries:
        try:
            response = requests.get(url, headers=headers, auth=auth)
            
            if response.status_code == 503:
                # Rate limited
                print(f"Rate limited. Waiting {wait_time}s...")
                time.sleep(wait_time)
                wait_time *= 2
                retries += 1
                continue
            
            response.raise_for_status()
            return response.json()
            
        except requests.exceptions.HTTPError as e:
            if e.response.status_code == 404:
                print("Resource not found")
                return None
            elif e.response.status_code == 403:
                print("Access denied")
                return None
            else:
                raise
    
    raise Exception("Max retries exceeded")
```

### Batch Operations

When updating multiple posts, use batch operations when available:

```python
def batch_update_tags(client, post_ids, tag_to_add):
    """Add a tag to multiple posts"""
    for post_id in post_ids:
        try:
            client.update_post(
                post_id,
                {"post[tag_string_diff]": tag_to_add}
            )
            print(f"Updated post {post_id}")
        except Exception as e:
            print(f"Failed to update {post_id}: {e}")
        
        # Respect rate limit
        time.sleep(1.1)
```

---

## Changelog & Version History

### Recent Changes (2024-2025)

- **Rails 7.2 Migration:** Upgraded from Rails 6 to 7.2
- **OpenAPI Spec:** Community-maintained spec available
- **OpenSearch Integration:** Migration from Elasticsearch to OpenSearch
- **Performance Improvements:** Optimized query performance
- **API Stability:** Mature, stable API with comprehensive testing

### Breaking Changes

None documented. The API maintains backward compatibility.

---

## FAQ

### General Questions

**Q: What's the difference between e621.net and e926.net?**  
A: e926.net is the safe-for-work version. The API is identical; both share the same database and endpoints.

**Q: Do I need an account to use the API?**  
A: No for read-only operations (GET requests). Yes for modifications (POST/PATCH/DELETE).

**Q: What programming languages can I use?**  
A: Any language that can make HTTP requests. Popular choices: Python, JavaScript, Ruby, PHP, Java, C#, Go.

**Q: Is there an official API client library?**  
A: No official client, but many community-maintained libraries exist. Check GitHub for "e621 api client" + your language.

### Rate Limiting

**Q: How do I know if I'm being rate limited?**  
A: You'll receive HTTP 503 responses. Implement exponential backoff and respect the 1 req/sec guideline.

**Q: Can I request a higher rate limit?**  
A: No. Use database exports for bulk data needs instead of API crawling.

**Q: Does pagination count toward rate limits?**  
A: Yes. Each page request counts as one request.

### Authentication

**Q: How do I generate an API key?**  
A: Log in → Account → My Profile → Generate API Key

**Q: Can I share my API key?**  
A: No. API keys are personal and tied to your account permissions.

**Q: What happens if my API key is compromised?**  
A: Regenerate it immediately in your profile settings. The old key is instantly invalidated.

### Data & Content

**Q: Can I download all posts?**  
A: Use database exports (https://e621.net/db_export/) instead of crawling the API.

**Q: How often are database exports updated?**  
A: Daily, typically overnight US time.

**Q: Can I upload content via API?**  
A: Yes, via `/uploads.json`. Ensure you follow uploading guidelines and respect DNP lists.

**Q: What file formats are supported?**  
A: Images: PNG, JPG, GIF, WebP. Video: MP4, WebM. SWF (Flash) support is deprecated.

### Technical

**Q: Does the API support webhooks?**  
A: No webhook system exists. Poll the API or use RSS feeds for updates.

**Q: Can I use the API for commercial purposes?**  
A: Review the Terms of Service. Generally allowed but consult legal requirements for your jurisdiction.

**Q: Is there API documentation in other languages?**  
A: This documentation is in English. Community translations may exist but are not officially maintained.

---

## Support & Contact

### Official Support

- **Help Pages:** https://e621.net/help
- **Forum:** https://e621.net/forum_topics
- **Discord:** Community-run (check forum)

### Reporting Issues

- **API Bugs:** Report on GitHub: https://github.com/e621ng/e621ng/issues
- **Content Issues:** Use site's internal reporting system
- **Security Issues:** See SECURITY.md in GitHub repository

### Contributing

The e621ng codebase is open source:
- **Repository:** https://github.com/e621ng/e621ng
- **License:** MIT
- **Contributors:** 63 active contributors
- **CLA:** Contributor License Agreement required (see CLA.md)

**Ways to Contribute:**
- Code contributions (pull requests)
- Bug reports
- Documentation improvements
- OpenAPI spec updates
- Community tool development

---

## Appendix

### User Levels

| Level | Name | Upload Limit | Permissions |
|-------|------|--------------|-------------|
| 10 | Blocked | 0 | Read-only, cannot interact |
| 20 | Member | 10/day | Basic functionality |
| 30 | Privileged | 10/day | Enhanced features |
| 33 | Contributor | Unlimited | Unrestricted uploads |
| 34 | Former Staff | Unlimited | Ex-staff privileges |
| 35 | Janitor | Unlimited | Can approve posts, lock tags |
| 40 | Moderator | Unlimited | Full moderation tools |
| 50 | Admin | Unlimited | Site administration |
| 60 | Owner | Unlimited | Full system access |

### Post Ratings

| Code | Rating | Description |
|------|--------|-------------|
| `s` | Safe | General audience, no mature content |
| `q` | Questionable | Suggestive but not explicit |
| `e` | Explicit | Adult/NSFW content |

### Post File Structure

```json
{
  "file": {
    "width": 2146,
    "height": 1717,
    "ext": "png",
    "size": 3202517,
    "md5": "e6a1c52f9b0741c8ea3a6f35ea0f743b",
    "url": "https://static1.e621.net/data/..."
  },
  "preview": {
    "width": 320,
    "height": 256,
    "url": "https://static1.e621.net/data/preview/..."
  },
  "sample": {
    "has": true,
    "height": 960,
    "width": 1200,
    "url": "https://static1.e621.net/data/sample/...",
    "alternates": {
      "720p": {
        "type": "video",
        "height": 720,
        "width": 1280,
        "urls": ["https://..."]
      }
    }
  }
}
```

### Common HTTP Headers

**Request Headers:**
```http
User-Agent: MyApp/1.0 (by username on e621)
Authorization: Basic <base64(username:api_key)>
Content-Type: application/json
Accept: application/json
```

**Response Headers:**
```http
Content-Type: application/json; charset=utf-8
X-Request-Id: abc123def456
Cache-Control: max-age=0, private, must-revalidate
```

---

## License

This documentation is provided for informational purposes. The e621.net API and service are subject to their [Terms of Service](https://e621.net/static/terms_of_service).

The e621ng software is licensed under the MIT License. See: https://github.com/e621ng/e621ng/blob/master/LICENSE

---

**Document Version:** 1.0  
**Last Updated:** December 15, 2025  
**Maintained By:** e621 Community  
**Sources:**
1. https://e621.net/help/api
2. https://e621.wiki/openapi.yaml
3. https://github.com/e621ng/e621ng
4. https://github.com/e621ng/e621ng/wiki
5. Live API endpoint testing

For the most up-to-date information, always refer to the official e621.net help pages and GitHub repository.