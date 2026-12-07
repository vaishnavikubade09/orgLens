/**
 * Reads Apex code coverage from the Tooling API (ApexCodeCoverageAggregate)
 * and formats the classes below a coverage threshold.
 */
public with sharing class CoverageService {

    /**
     * Coverage of one Apex class or trigger. Sorts from lowest to highest coverage.
     */
    public class ClassCoverage implements Comparable {
        public String name;
        public Integer covered;
        public Integer total;

        /**
         * Calculates the coverage percentage.
         * @return Covered lines divided by total lines, from 0 to 100
         */
        public Integer percent() {
            return total == 0 ? 100 : Math.round(100.0 * covered / total);
        }

        // Lets list.sort() put the lowest coverage first
        /**
         * Sorts by coverage, lowest first.
         * @param other The ClassCoverage to compare with
         * @return A negative number, zero or a positive number
         */
        public Integer compareTo(Object other) {
            return percent() - ((ClassCoverage) other).percent();
        }
    }

    /**
     * Gets the current coverage of every Apex class and trigger in the org.
     * @return One ClassCoverage per class or trigger
     */
    public static List<ClassCoverage> getCoverage() {
        List<ClassCoverage> result = new List<ClassCoverage>();
        for (Map<String, Object> rec : ToolingClient.query(
                'SELECT ApexClassOrTrigger.Name, NumLinesCovered, NumLinesUncovered '
                + 'FROM ApexCodeCoverageAggregate')) {
            Map<String, Object> item = (Map<String, Object>) rec.get('ApexClassOrTrigger');
            ClassCoverage c = new ClassCoverage();
            c.name = item == null ? 'Unknown' : (String) item.get('Name');
            c.covered = (Integer) rec.get('NumLinesCovered');
            c.total = c.covered + (Integer) rec.get('NumLinesUncovered');
            result.add(c);
        }
        return result;
    }

    /**
     * Builds a readable report of the classes below a coverage threshold.
     * @param all Coverage for all classes
     * @param minPercent Classes below this percentage are listed
     * @return The report text for the agent
     */
    public static String formatBelow(List<ClassCoverage> all, Integer minPercent) {
        List<ClassCoverage> below = new List<ClassCoverage>();
        for (ClassCoverage c : all) {
            if (c.total > 0 && c.percent() < minPercent) {
                below.add(c);
            }
        }
        if (below.isEmpty()) {
            return 'All Apex classes and triggers are at or above ' + minPercent + '% coverage.';
        }
        below.sort();
        List<String> lines = new List<String>();
        for (ClassCoverage c : below) {
            lines.add(c.name + ': ' + c.percent() + '% (' + c.covered + ' of ' + c.total + ' lines)');
        }
        return below.size() + ' below ' + minPercent + '%:\n' + String.join(lines, '\n');
    }
}