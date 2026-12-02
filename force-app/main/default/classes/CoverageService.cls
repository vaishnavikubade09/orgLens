public with sharing class CoverageService {

    public class ClassCoverage implements Comparable {
        public String name;
        public Integer covered;
        public Integer total;

        public Integer percent() {
            return total == 0 ? 100 : Math.round(100.0 * covered / total);
        }

        // Lets list.sort() put the lowest coverage first
        public Integer compareTo(Object other) {
            return percent() - ((ClassCoverage) other).percent();
        }
    }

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