/**
 * PromptClient that calls the Einstein Models API (aiplatform.ModelsAPI).
 * Used because Prompt Builder templates failed when called from Apex.
 */
public with sharing class ModelsApiPromptClient implements PromptClient {
    private static final String INSTRUCTIONS =
        'You are a senior Salesforce developer. Explain the following automation to a '
        + 'Salesforce admin in at most 5 short bullet points: what starts it, what it changes, '
        + 'and any risks or overlaps. Only describe what is in the definition. Do not guess.\n\n'
        + 'Definition:\n';

    public String generate(String templateApiName, String sourceText) {
        aiplatform.ModelsAPI.createGenerations_Request request =
            new aiplatform.ModelsAPI.createGenerations_Request();
        request.modelName = 'sfdc_ai__DefaultOpenAIGPT4OmniMini';   // check the names your org offers
        aiplatform.ModelsAPI_GenerationRequest body = new aiplatform.ModelsAPI_GenerationRequest();
        body.prompt = INSTRUCTIONS + sourceText;
        request.body = body;

        aiplatform.ModelsAPI.createGenerations_Response response =
            new aiplatform.ModelsAPI().createGenerations(request);
        return response.Code200.generation.generatedText;
    }
}