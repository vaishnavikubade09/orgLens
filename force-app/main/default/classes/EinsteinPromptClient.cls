
/**
 * PromptClient that runs a Prompt Builder template through ConnectApi.EinsteinLLM.
 * Kept as an alternative; it works in Prompt Builder but failed when called from Apex.
 */
public with sharing class EinsteinPromptClient implements PromptClient {
    public String generate(String templateApiName, String sourceText) {
        ConnectApi.WrappedValue source = new ConnectApi.WrappedValue();
        source.value = sourceText;

        ConnectApi.EinsteinPromptTemplateGenerationsInput input =
            new ConnectApi.EinsteinPromptTemplateGenerationsInput();
        input.isPreview = false;
        // 'Source' must match the input's API name from Step 2
        input.inputParams = new Map<String, ConnectApi.WrappedValue>{ 'Input:Source' => source };

        ConnectApi.EinsteinPromptTemplateGenerationsRepresentation result =
            ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(templateApiName, input);
        return result.generations[0].text;
    }
}