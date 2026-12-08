from pydantic import BaseModel, Field


class Profile(BaseModel):
    full_name: str
    email: str | None
    age: int | None = Field(description="null = not filled in yet (old accounts)")
    department: str | None = Field(description="department code, e.g. 'cs'; null = not filled in")
    complete: bool = Field(description="name, age and department are all valid")


class ProfileIn(BaseModel):
    """The rules are checked in service.save (clear error codes for the app),
    not by Pydantic, so the app gets invalid_name / age_out_of_range /
    unknown_department instead of a generic validation_error."""

    full_name: str = Field(max_length=200)
    age: int
    department: str = Field(max_length=40)
