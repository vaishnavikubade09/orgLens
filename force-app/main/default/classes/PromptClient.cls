/**
 * Sends a prompt to an AI model. An interface, so the AI provider can be
 * swapped and tests can use a fake client.
 */
public interface PromptClient {

    /**
     * Generates text from a prompt.
     * @param templateApiName The prompt template or prompt name
     * @param sourceText The source code or Flow metadata to explain
     * @return The generated text
     */
    String generate(String templateApiName, String sourceText);
}