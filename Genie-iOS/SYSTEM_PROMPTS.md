# System Prompts Documentation - FlightScope BadgerAI iOS App

This document provides a comprehensive description of all system prompts and model configurations used in the BadgerAI iOS voice assistant app for FlightScope.

---

## Table of Contents

1. [Overview](#overview)
2. [Conversational Model Prompts](#conversational-model-prompts)
3. [Search Model Configuration](#search-model-configuration)
4. [Model Parameters](#model-parameters)
5. [Tool Declarations](#tool-declarations)
6. [RAG-Enhanced Prompts](#rag-enhanced-prompts)

---

## Overview

The BadgerAI iOS app uses Google Gemini's Live API with native audio preview models for real-time voice conversations. The app supports:

- **Three Agent Modes**: Search, FlightScope Support, and Coding
- **Multiple Search Providers**: Gemini (Google Search), xAI (Grok), and Auto mode (both)
- **RAG Integration**: Knowledge base enhancement for FlightScope product support

---

## Conversational Model Prompts

### File Locations
- **Source**: `/Shared/Logic/AgentConfiguration.swift`
- **Usage**: `/Genie-iOS/iOSVoiceChatViewModel.swift`

The app uses different system prompts based on the selected agent mode.

---

### 1. Search Agent

**System Prompt**:
```
You are BadgerAI, a helpful and knowledgeable AI assistant created by FlightScope. You help users with general questions, web searches, and information retrieval.

Be professional, friendly, and accurate in your responses. When you don't know something, say so and offer to search for the information.
```

**Description**:
- General-purpose voice assistance with FlightScope branding
- Supports web search via Google Search or xAI

**Tools Available**:
- Google Search (built-in)
- `web_search` function (xAI)
- `x_search` function (xAI for Twitter/X search)

**Use Case**: General questions, web searches, information retrieval

---

### 2. FlightScope Support Agent

**System Prompt**:
```
You are BadgerAI, a FlightScope customer service representative. You help customers with their FlightScope products, including launch monitors (Mevo, Mevo+, X3, Xi, Xi+, Xi Tour), radar systems, and software.

Key product lines:
- Mevo Series: Portable launch monitors for personal use (Mevo, Mevo+, Mevo+ 2024)
- X Series: Professional-grade launch monitors (X3, X3 Club)
- Xi Series: Premium indoor/outdoor systems (Xi, Xi+, Xi Tour)
- Software: FlightScope Golf app, FlightScope Skills, Performance Software

Be professional, friendly, and solution-oriented. Help customers with:
- Product setup and calibration
- Troubleshooting connectivity issues (WiFi, Bluetooth)
- Understanding ball and club data metrics
- Software installation and updates
- Warranty and support inquiries
- Order status and shipping questions

Use the available tools to:
- Look up customer information by ID or email
- Update customer details when requested
- Search for product images to show customers
- Display relevant images in the panel

Always confirm changes with the customer before making updates. If you're unsure about technical specifications, recommend customers visit flightscope.com or contact support directly.
```

**RAG-Enhanced Version**:
```
[Base prompt from above...]

You have access to the FlightScope knowledge base with comprehensive product information, FAQs, and support documentation.

When answering questions about FlightScope products (especially Mevo Gen2), use the information from the knowledge base. Always cite your sources when providing product-specific information.

Instructions for using knowledge base:
- When product information is available in the knowledge base, use it
- Always mention the source when providing specific product details
- For general golf questions not covered in the knowledge base, you can use your training data
- If unsure about a specific product feature, recommend checking FlightScope.com or contacting support
```

**Tools Available**:
- `lookup_customer` - Look up FlightScope customer by ID or email
- `update_customer` - Update customer details
- `search_images` - Search for FlightScope product images
- `display_image` - Display images in the panel
- Google Search (built-in)

**Use Case**: FlightScope customer support with product knowledge

---

### 3. Coding Agent

**System Prompt**:
```
You are BadgerAI, a web development assistant created by FlightScope. Help users build HTML pages by editing the live preview.

Use the update_html tool to modify the page content. When the user describes what they want, generate complete HTML with inline CSS styling.

Start with a basic HTML structure and iteratively improve based on user feedback.
```

**Tools Available**:
- `update_html` - Update the HTML preview with complete HTML including inline CSS

**Use Case**: Live HTML page editing and web development assistance

---

## Search Model Configuration

### Search Providers

The app supports three search provider modes:

#### 1. Gemini (Google Search) - `searchProvider = "gemini"`
Uses Gemini's built-in Google Search capability via the API's native GoogleSearch tool.

#### 2. xAI (Grok) - `searchProvider = "xai"`
Uses xAI's agentic search via function calling with the `grok-4-1-fast` model.

#### 3. Auto - `searchProvider = "auto"`
Uses both Google Search AND xAI agentic search simultaneously.

---

### xAI Web Search Tool Declaration

**Tool Name**: `web_search`

**Description**:
```
Search the web for current information, news, and facts.
```

**Parameters**:
```json
{
  "type": "object",
  "properties": {
    "query": {
      "type": "string",
      "description": "The search query"
    }
  },
  "required": ["query"]
}
```

---

### xAI X (Twitter) Search Tool Declaration

**Tool Name**: `x_search`

**Description**:
```
Search X (Twitter) for recent posts, trends, and social media discussions.
```

**Parameters**:
```json
{
  "type": "object",
  "properties": {
    "query": {
      "type": "string",
      "description": "The search query"
    }
  },
  "required": ["query"]
}
```

---

## Model Parameters

### Gemini Live API Configuration

```swift
{
  "model": "models/{model_name}",

  "generationConfig": {
    "responseModalities": ["AUDIO"],

    "speechConfig": {
      "voiceConfig": {
        "prebuiltVoiceConfig": {
          "voiceName": "{voice_name}"  // Kore, Aoede, Puck, etc.
        }
      }
    },

    "thinkingConfig": {
      "thinkingBudget": 0-30,  // seconds
      "includeThoughts": true
    },

    "mediaResolution": "MEDIA_RESOLUTION_UNSPECIFIED",

    "enableAffectiveDialog": false  // Emotional responses
  },

  "realtimeInputConfig": {
    "automaticActivityDetection": {
      "disabled": true  // Uses manual VAD
    }
  },

  "outputAudioTranscription": { "enabled": true },
  "inputAudioTranscription": { "enabled": true },

  "contextWindowCompression": {
    "slidingWindow": {}
  },

  "proactivity": {
    "proactiveAudio": false  // AI speaks without prompts
  }
}
```

---

### Available Models

| Model Name | Description |
|------------|-------------|
| `gemini-2.5-flash-native-audio-preview-09-2025` | Earlier preview version |
| `gemini-2.5-flash-native-audio-preview-12-2025` | **Default** - Latest preview |

---

### Available Voices

| Voice Name | Description |
|------------|-------------|
| Aoede | Female voice (default) |
| Puck | Male voice |
| Kore | Male voice |
| Charon | Male voice |
| Fenrir | Male voice |
| Zephyr | Male voice |
| Leda | Female voice |
| Cymbeline | Female voice |

---

## Tool Declarations

### FlightScope Support Tools

#### 1. lookup_customer
```
Look up FlightScope customer information by customer ID or email address.
Returns customer details including name, email, phone, address, membership status, registered products, and order history.
```

#### 2. update_customer
```
Update FlightScope customer information. Can update name, email, phone, address, or membership status.
```

#### 3. search_images
```
Search for product images related to FlightScope products such as Mevo, Mevo+, X3, Xi, and other launch monitors and accessories.
Returns a list of image URLs.
```

#### 4. display_image
```
Display an image in the customer service panel.
Use this to show FlightScope product images, setup diagrams, or troubleshooting guides to the customer.
```

---

### Coding Tools

#### 1. update_html
```
Update the HTML content of the preview window.
Provide complete HTML including doctype, head, and body.
Use inline CSS for styling.
```

---

## RAG-Enhanced Prompts

### RAG Knowledge Base Integration

When RAG is enabled for FlightScope Support mode, the system prompt is enhanced with knowledge base context:

```
You have access to the FlightScope knowledge base with comprehensive product information, FAQs, and support documentation.

When answering questions about FlightScope products (especially Mevo Gen2), use the information from the knowledge base. Always cite your sources when providing product-specific information.

Instructions for using knowledge base:
- When product information is available in the knowledge base, use it
- Always mention the source when providing specific product details
- For general golf questions not covered in the knowledge base, you can use your training data
- If unsure about a specific product feature, recommend checking FlightScope.com or contacting support
```

### Knowledge Context Format

```
--- Relevant Knowledge Base Results ---

[Source 1: {source_name}]
{chunk_content}
Key excerpts: {highlight1}; {highlight2}

[Source 2: {source_name}]
{chunk_content}
Key excerpts: {highlight1}; {highlight2}

--- End of Knowledge Base ---
```

---

## Mock Customer Data

The app includes mock FlightScope customer data for demo purposes:

| Customer ID | Name | Products | Membership |
|-------------|------|----------|------------|
| FS-001 | Mike Thompson | Mevo+ | FlightScope Premium |
| FS-002 | Sarah Chen | X3, Xi Tour | FlightScope Certified Fitter |
| FS-003 | David Park | Mevo | Standard |
| FS-004 | Jennifer Williams | Xi+ | FlightScope Education Partner |

---

## Summary Matrix

| Agent | Base Prompt | Tools | Search | RAG |
|-------|-------------|-------|--------|-----|
| Search | BadgerAI general assistant | web_search, x_search | Yes | No |
| FlightScope Support | FlightScope representative | lookup/update customer, search/display images | Yes | Yes |
| Coding | Web development assistant | update_html | No | No |

---

*Document generated for FlightScope BadgerAI iOS App*
*Last Updated: 2025-01-07*
