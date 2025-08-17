from datetime import date
from app.report import generate_pdf


def test_generate_pdf_with_insights():
    """Test PDF generation with sample insights"""
    person_id = "U001"
    report_date = date(2025, 8, 16)

    insights = {
        "heart": {
            "organ": "heart",
            "score": 85,
            "band": "green",
            "drivers": ["Good heart rate variability", "Normal resting heart rate"],
            "action": "Continue current cardiovascular routine",
            "why": "Heart metrics are within optimal ranges.",
        },
        "brain": {
            "organ": "brain",
            "score": 72,
            "band": "amber",
            "drivers": ["Elevated stress markers", "Reduced sleep quality"],
            "action": "Practice stress management techniques",
            "why": "Brain shows signs of moderate stress.",
        },
        "gut": {
            "organ": "gut",
            "score": 45,
            "band": "red",
            "drivers": ["Poor digestive markers", "Inflammation detected"],
            "action": "Consult healthcare provider",
            "why": "Gut health requires immediate attention.",
        },
        "muscle": {
            "organ": "muscle",
            "score": 90,
            "band": "green",
            "drivers": ["Good recovery metrics", "Optimal activity levels"],
            "action": "Maintain current exercise routine",
            "why": "Muscle health is excellent.",
        },
    }

    pdf_data = generate_pdf(person_id, report_date, insights)

    # Check that it's a valid PDF
    assert pdf_data.startswith(b"%PDF")
    assert len(pdf_data) > 1000  # Should be a reasonable size


def test_generate_pdf_with_missing_insights():
    """Test PDF generation with missing insights"""
    person_id = "U001"
    report_date = date(2025, 8, 16)

    insights = {
        "heart": {
            "organ": "heart",
            "score": None,
            "band": None,
            "drivers": [],
            "action": "No data available",
            "why": "Insufficient data for analysis.",
        },
        "brain": {
            "organ": "brain",
            "score": 72,
            "band": "amber",
            "drivers": ["Elevated stress markers"],
            "action": "Practice stress management",
            "why": "Brain shows signs of stress.",
        },
        # Missing gut and muscle
    }

    pdf_data = generate_pdf(person_id, report_date, insights)

    # Check that it's a valid PDF
    assert pdf_data.startswith(b"%PDF")
    assert len(pdf_data) > 1000  # Should be a reasonable size


def test_generate_pdf_with_empty_insights():
    """Test PDF generation with empty insights"""
    person_id = "U001"
    report_date = date(2025, 8, 16)

    insights = {}

    pdf_data = generate_pdf(person_id, report_date, insights)

    # Check that it's a valid PDF
    assert pdf_data.startswith(b"%PDF")
    assert len(pdf_data) > 1000  # Should be a reasonable size


def test_generate_pdf_with_numeric_score():
    """Test PDF generation with numeric score values"""
    person_id = "U001"
    report_date = date(2025, 8, 16)

    insights = {
        "heart": {
            "organ": "heart",
            "score": 85.7,  # Float score
            "band": "green",
            "drivers": ["Good metrics"],
            "action": "Continue routine",
            "why": "Heart is healthy.",
        }
    }

    pdf_data = generate_pdf(person_id, report_date, insights)

    # Check that it's a valid PDF
    assert pdf_data.startswith(b"%PDF")
    assert len(pdf_data) > 1000  # Should be a reasonable size


def test_generate_pdf_with_string_score():
    """Test PDF generation with string score values"""
    person_id = "U001"
    report_date = date(2025, 8, 16)

    insights = {
        "heart": {
            "organ": "heart",
            "score": "—",  # String score
            "band": None,
            "drivers": ["No data"],
            "action": "No action",
            "why": "No data available.",
        }
    }

    pdf_data = generate_pdf(person_id, report_date, insights)

    # Check that it's a valid PDF
    assert pdf_data.startswith(b"%PDF")
    assert len(pdf_data) > 1000  # Should be a reasonable size


def test_generate_pdf_with_long_text():
    """Test PDF generation with long text fields"""
    person_id = "U001"
    report_date = date(2025, 8, 16)

    long_action = "This is a very long action text that should wrap properly in the PDF layout and not cause any formatting issues or overflow problems."
    long_drivers = [
        "Very long driver description that might wrap to multiple lines",
        "Another long driver",
        "Third long driver",
    ]

    insights = {
        "heart": {
            "organ": "heart",
            "score": 85,
            "band": "green",
            "drivers": long_drivers,
            "action": long_action,
            "why": "This is a very long explanation that should also wrap properly in the PDF layout.",
        }
    }

    pdf_data = generate_pdf(person_id, report_date, insights)

    # Check that it's a valid PDF
    assert pdf_data.startswith(b"%PDF")
    assert len(pdf_data) > 1000  # Should be a reasonable size


def test_generate_pdf_structure():
    """Test that PDF has proper structure and layout"""
    person_id = "U001"
    report_date = date(2025, 8, 16)

    insights = {
        "heart": {
            "organ": "heart",
            "score": 85,
            "band": "green",
            "drivers": ["Good metrics"],
            "action": "Continue routine",
            "why": "Heart is healthy.",
        }
    }

    pdf_data = generate_pdf(person_id, report_date, insights)

    # Check that it's a valid PDF
    assert pdf_data.startswith(b"%PDF")

    # Check for PDF structure markers
    pdf_text = pdf_data.decode("latin-1", errors="ignore")

    # Should contain PDF objects and structure
    assert "/Type /Page" in pdf_text or "/Pages" in pdf_text
    assert "/Font" in pdf_text
    assert "/MediaBox" in pdf_text
