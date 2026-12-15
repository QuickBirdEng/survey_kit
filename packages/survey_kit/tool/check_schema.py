import json
from pathlib import Path
import unittest

from jsonschema import Draft202012Validator


ROOT = Path(__file__).resolve().parents[1]


def read_json(path):
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


class SurveySchemaTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        schema = read_json("schema/survey.schema.json")
        Draft202012Validator.check_schema(schema)
        cls.validator = Draft202012Validator(schema)
        cls.survey = read_json("test/fixtures/survey_definition.json")

    def test_examples(self):
        self.validator.validate(self.survey)
        self.validator.validate(read_json("example/assets/json_survey.json"))

    def test_legacy_and_nullable_values(self):
        start = {"id": "start", "content": [], "answerFormat": None}
        time = {"type": "time", "defaultValue": {"hour": None, "minute": None}}
        self.validator.validate({
            "id": "legacy",
            "type": "navigable",
            "steps": [start, {"id": "end", "content": [], "answerFormat": time}],
            "initalStep": start,
            "navigationRules": {"start": {"destinationStepIdentifier": "end"}},
        })

    def test_invalid_shapes(self):
        for changes in [
            {"id": " "},
            {"type": "unknown"},
            {"version": 1},
            {"steps": []},
            {"steps": [{"id": "missing-content"}]},
            {"steps": [{"content": [{"type": "image"}]}]},
            {"steps": [{"content": [{"type": "other"}]}]},
            {"steps": [{"content": [{"type": "section", "title": "Title"}]}]},
            {"steps": [{"content": [{"type": "lottie", "url": None}]}]},
            {"steps": [{"content": [], "visibleWhen": {"first": [1]}}]},
            {"rules": [{"type": "direct", "triggerStepIdentifier": "start"}]},
            {"rules": [{"values": {"yes": "end"}}]},
            {"rules": [{"triggerStepIdentifier": {}, "values": {}}]},
            {"rules": [{"triggerStepIdentifier": "start", "values": {"yes": 1}}]},
        ]:
            with self.subTest(changes=changes):
                self.assertFalse(self.validator.is_valid({**self.survey, **changes}))

    def test_invalid_answers(self):
        for answer in [
            {"type": "other"},
            {"type": "text", "maxLines": 0},
            {"type": "bool", "positiveAnswer": "Yes"},
            {"type": "integer", "defaultValue": 1.5},
            {"type": "double", "defaultValue": "zero"},
            {"type": "multiple_double", "hints": ["X"], "defaultValues": [1]},
            {"type": "date", "defaultDate": "invalid"},
            {"type": "time", "defaultValue": {"hour": 24, "minute": 60}},
            {"type": "time", "defaultValue": {"hour": 10, "minute": None}},
            {"type": "scale", "minimumValue": 0, "maximumValue": 1, "defaultValue": 0, "step": 0},
            {"type": "single", "textChoices": []},
            {"type": "multi", "textChoices": [{"value": "a"}]},
            {"type": "multiple_auto_complete", "textChoices": [], "suggestions": [{}]},
        ]:
            with self.subTest(answer=answer):
                step = {"content": [], "answerFormat": answer}
                self.assertFalse(self.validator.is_valid({**self.survey, "steps": [step]}))


if __name__ == "__main__":
    unittest.main()
